// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:github/github.dart' as github;

import 'sites.dart';

/// The hidden HTML comment that identifies
/// the combined preview comment on a pull request.
const String previewCommentMarker = '<!-- flutter-preview -->';

/// The state of a site's staged preview.
enum PreviewStatus {
  /// Building and deploying, with no earlier preview to link to.
  pending('⏳ Building'),

  /// Building and deploying, with an earlier preview still available.
  rebuilding('⏳ Rebuilding'),

  /// Deployed and available to visit.
  ready('✅ Ready'),

  /// The latest build or deployment failed.
  failed('❌ Failed');

  const PreviewStatus(this.label);

  /// The text shown for this status in the preview comment.
  final String label;
}

/// The state of one [Site]'s staged preview,
/// as tracked in the combined preview comment.
final class PreviewEntry {
  /// Creates an entry for a preview with the specified state.
  const PreviewEntry({required this.status, this.url, required this.commitSha});

  /// The status of the latest build and deployment.
  final PreviewStatus status;

  /// The URL of the most recent successful deployment,
  /// or `null` if there hasn't been one.
  ///
  /// Kept while a newer commit builds or after it fails,
  /// so it might serve an older commit than [commitSha].
  final String? url;

  /// The SHA of the commit that [status] describes.
  final String commitSha;

  /// Converts this entry to a JSON-encodable map
  /// that [fromJson] can parse.
  Map<String, Object?> toJson() => {
    'status': status.name,
    'url': ?url,
    'commitSha': commitSha,
  };

  /// Parses an entry from decoded [json] in the format produced by [toJson].
  ///
  /// Treats an unrecognized `status` as [PreviewStatus.ready] and
  /// also accepts the legacy format that has a `url` but no `status`.
  ///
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

/// Parses the entry for each site from a preview [commentBody].
///
/// Reads the hidden metadata written by [buildPreviewCommentBody],
/// skipping unknown sites and invalid entries.
///
/// Returns an empty map if the metadata is missing or isn't valid JSON.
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

/// Builds the Markdown body of the combined preview comment for [previews].
///
/// The body is a table with a row for each site in [Site.values] order,
/// preceded by hidden metadata that [parsePreviewCommentEntries] reads back.
///
/// If [repoFullName] is specified,
/// each commit SHA links to its commit on GitHub.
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

/// Returns the first comment on [issueNumber] in [repository] that
/// contains the [previewCommentMarker], or `null` if there isn't one.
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

/// Records [status] for [site] in the pull request's preview comment,
/// creating the comment if it doesn't exist yet.
///
/// Entries for other sites are left unchanged.
/// If [stagingUrl] is `null`, the site's previous URL is kept.
/// A [PreviewStatus.pending] update for a site that already has a URL
/// is recorded as [PreviewStatus.rebuilding].
///
/// Returns `0` on success or `1` if a GitHub API call fails.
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
