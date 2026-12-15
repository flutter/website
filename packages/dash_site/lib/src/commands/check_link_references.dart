// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;

import '../config.dart';
import '../runner.dart';
import '../utils.dart';

/// Checks built HTML files for unrendered Markdown reference-style links.
final class CheckLinkReferencesCommand extends Command<int> {
  @override
  String get description =>
      'Verify there are no unlinked/broken '
      'Markdown link references in the generated site output.';

  @override
  String get name => 'check-link-references';

  @override
  Future<int> run() async => _checkLinkReferences(dashSiteConfig, selectedSite);
}

int _checkLinkReferences(DashSiteConfig config, SiteConfig site) {
  print('Checking for broken Markdown link references...');

  final directory = findBuildOutputDirectory(config, site);
  if (directory == null) return 1;

  final filesToInvalidReferences = findInvalidLinkReferences(directory);

  if (filesToInvalidReferences.isNotEmpty) {
    stderr.writeln('Error: Invalid link references found!');

    filesToInvalidReferences.forEach((sourceFile, invalidReferences) {
      stderr.writeln('\n$sourceFile:');
      for (final invalidReference in invalidReferences) {
        stderr.writeln(invalidReference);
      }
    });

    return 1;
  }

  print('No invalid link references found.');

  return 0;
}

/// Finds all invalid link references within generated HTML files
/// in the specified [directory].
Map<String, List<String>> findInvalidLinkReferences(Directory directory) {
  final invalidReferences = <String, List<String>>{};

  for (final file in listHtmlFiles(directory)) {
    final results = findInvalidLinkReferencesInHtml(file.readAsStringSync());
    if (results.isNotEmpty) {
      invalidReferences[path.relative(file.path, from: directory.path)] =
          results;
    }
  }

  return invalidReferences;
}

/// Finds unrendered Markdown reference-style link patterns in raw [content].
List<String> findInvalidLinkReferencesInHtml(String content) {
  var transformedContent = content;
  for (final replacement in _allReplacements) {
    transformedContent = transformedContent.replaceAll(replacement, '');
  }

  final invalidFound = _invalidLinkReferencePattern.allMatches(
    transformedContent,
  );

  if (invalidFound.isEmpty) {
    return const [];
  }

  return invalidFound
      .map((e) => e[0])
      .whereType<String>()
      .toList(growable: false);
}

final RegExp _htmlCommentPattern = RegExp(r'<!--.*?-->', dotAll: true);
final RegExp _codeBlockPattern = RegExp(r'<pre.*?</pre>', dotAll: true);
final RegExp _pullRequestTitlePattern = RegExp(
  r'<p><a href="https://github.com/.*?/pull/\d+">\d+</a>.*?</p>',
  dotAll: true,
);
final RegExp _pullRequestTitleInListItemPattern = RegExp(
  r'<li>(?:(?!<li>).)*?in\s+(?:<a[^>]*?href="https://github\.com/[^/]+/[^/]+/pull/\d+">[\d]+</a>|https://github\.com/[^/]+/[^/]+/pull/\d+)(?:(?!<li>).)*?</li>',
  dotAll: true,
);

final List<RegExp> _allReplacements = [
  _htmlCommentPattern,
  _codeBlockPattern,
  _pullRequestTitlePattern,
  _pullRequestTitleInListItemPattern,
];

final RegExp _invalidLinkReferencePattern = RegExp(r'\[[^\[\]]+]\[[^\[\]]*]');
