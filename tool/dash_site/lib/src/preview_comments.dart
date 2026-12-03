// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:github/github.dart' as github;

import 'sites.dart';

/// Marker used to identify the combined staging preview comment.
const String previewCommentMarker = '<!-- flutter-preview -->';

/// The deployment and build status of a preview.
enum PreviewStatus {
  pending('⏳ Building'),
  rebuilding('⏳ Rebuilding'),
  ready('✅ Ready'),
  failed('❌ Failed');

  const PreviewStatus(this.label);

  /// Human-readable label with an emoji indicator.
  final String label;
}

/// Staged preview metadata for a single [Site].
final class PreviewEntry {
  const PreviewEntry({required this.status, this.url, required this.commitSha});

  /// The build and deployment status of this preview.
  final PreviewStatus status;

  /// The public staging URL of the most recent successful deploy, if any.
  final String? url;

  /// The commit SHA for which this preview was built or deployed.
  final String commitSha;

  /// Returns a JSON-encodable representation of this entry,
  /// suitable for parsing with [fromJson].
  Map<String, Object?> toJson() => {
    'status': status.name,
    'url': ?url,
    'commitSha': commitSha,
  };

  /// Parses a [PreviewEntry] from decoded [json] as produced by [toJson].
  ///
  /// Also accepts the legacy format without a `status`,
  /// treating it as [PreviewStatus.ready].
  /// Returns `null` if [json] isn't a valid entry.
  static PreviewEntry? fromJson(Object? json) {
    if (json
        case final Map<String, Object?> map &&
            {
              'status': final String statusName,
              'commitSha': final String commitSha,
            }
        when commitSha.isNotEmpty) {
      final status =
          PreviewStatus.values.asNameMap()[statusName] ?? PreviewStatus.ready;
      final url = map['url'] as String?;
      return PreviewEntry(status: status, url: url, commitSha: commitSha);
    }

    if (json
        case <String, Object?>{
          'url': final String url,
          'commitSha': final String commitSha,
        }
        when url.isNotEmpty && commitSha.isNotEmpty) {
      return PreviewEntry(
        status: PreviewStatus.ready,
        url: url,
        commitSha: commitSha,
      );
    }

    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PreviewEntry &&
          other.status == status &&
          other.url == url &&
          other.commitSha == commitSha;

  @override
  int get hashCode => Object.hash(status, url, commitSha);

  @override
  String toString() =>
      'PreviewEntry(status: $status, url: $url, commitSha: $commitSha)';
}

/// Parses existing [PreviewEntry] values by site from a preview [commentBody].
///
/// Reads machine-readable JSON metadata from the
/// `<!-- flutter-preview-data: ... -->` marker.
Map<Site, PreviewEntry> parsePreviewCommentEntries(String commentBody) {
  final entries = <Site, PreviewEntry>{};

  final jsonStr = RegExp(r'<!--\s*flutter-preview-data:\s*(\{.*?\})\s*-->')
      .firstMatch(commentBody)
      ?.group(1);
  if (jsonStr == null) return entries;

  try {
    final decoded = jsonDecode(jsonStr) as Object?;
    if (decoded is! Map<String, Object?>) return entries;

    final siteMap = Site.values.asNameMap();
    for (final MapEntry(:key, :value) in decoded.entries) {
      final site = siteMap[key];
      if (site == null) continue;
      if (PreviewEntry.fromJson(value) case final entry?) {
        entries[site] = entry;
      }
    }
  } catch (_) {
    // Ignore malformed JSON metadata.
  }

  return entries;
}

/// Generates the Markdown body for the combined staging preview comment.
///
/// Formats a table dashboard with status emojis, preview links, and
/// commit links for all staged sites.
String buildPreviewCommentBody(
  Map<Site, PreviewEntry> previews, {
  String? repoFullName,
}) {
  final buffer = StringBuffer();
  buffer.writeln(previewCommentMarker);

  final data = {
    for (final MapEntry(:key, :value) in previews.entries)
      key.name: value.toJson(),
  };
  buffer.writeln('<!-- flutter-preview-data: ${jsonEncode(data)} -->');
  buffer.writeln('### 🚀 Staged previews');
  buffer.writeln();
  buffer.writeln('| Site | Status | Preview link | Commit |');
  buffer.writeln('| :--- | :--- | :--- | :--- |');

  // Iterate over all sites rather than the map's keys
  // so the rows are always in declaration order.
  for (final site in Site.values) {
    final entry = previews[site];
    if (entry == null) continue;

    final shortSha = entry.commitSha.length > 7
        ? entry.commitSha.substring(0, 7)
        : entry.commitSha;

    final commitDisplay = repoFullName != null
        ? '[`$shortSha`]'
              '(https://github.com/$repoFullName/commit/${entry.commitSha})'
        : '`$shortSha`';

    final previewLink = switch (entry) {
      PreviewEntry(:final url?) => '[Visit preview ↗]($url)',
      PreviewEntry(status: .pending || .rebuilding) => '_Deploying..._',
      PreviewEntry(status: .failed) => '_Failed_',
      PreviewEntry(status: .ready) => '—',
    };

    buffer.writeln(
      '| **${site.host}** | ${entry.status.label} | '
      '$previewLink | $commitDisplay |',
    );
  }

  return buffer.toString().trimRight();
}

/// Finds an existing preview comment on [issueNumber], if present.
Future<github.IssueComment?> _findExistingPreviewComment({
  required github.GitHub gitHub,
  required github.RepositorySlug repository,
  required int issueNumber,
}) async {
  await for (final comment in gitHub.issues.listCommentsByIssue(
    repository,
    issueNumber,
  )) {
    final body = comment.body;
    if (body != null && body.contains(previewCommentMarker)) {
      return comment;
    }
  }
  return null;
}

/// Updates or creates the staged preview comment on the pull request.
///
/// Sets the [status] and optional [stagingUrl] for [site] on the PR,
/// maintaining all site previews in a single dashboard comment.
///
/// Returns `0` on success or `1` if the GitHub API call fails.
Future<int> updatePreviewCommentOnGitHub({
  required Site site,
  required PreviewStatus status,
  String? stagingUrl,
  required int prNumber,
  required String repoFullName,
  required String commitSha,
  required String githubToken,
}) async {
  final gitHub = github.GitHub(
    auth: github.Authentication.withToken(githubToken),
  );
  try {
    final repository = github.RepositorySlug.full(repoFullName);

    final existingComment = await _findExistingPreviewComment(
      gitHub: gitHub,
      repository: repository,
      issueNumber: prNumber,
    );

    final previews = parsePreviewCommentEntries(existingComment?.body ?? '');

    final existingEntry = previews[site];
    final resolvedStatus =
        status == PreviewStatus.pending && existingEntry?.url != null
        ? PreviewStatus.rebuilding
        : status;
    final resolvedUrl = stagingUrl ?? existingEntry?.url;

    previews[site] = PreviewEntry(
      status: resolvedStatus,
      url: resolvedUrl,
      commitSha: commitSha,
    );

    final commentBody = buildPreviewCommentBody(
      previews,
      repoFullName: repoFullName,
    );

    if (existingComment?.id case final commentId?) {
      await gitHub.issues.updateComment(repository, commentId, commentBody);
    } else {
      await gitHub.issues.createComment(repository, prNumber, commentBody);
    }
  } on Exception catch (error) {
    stderr.writeln('Error: Failed to comment on the pull request: $error');
    return 1;
  } finally {
    gitHub.dispose();
  }

  return 0;
}
