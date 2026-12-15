// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:dash_site_core/dash_site_core.dart';
import 'package:path/path.dart' as path;

import 'src/commands/check_duplicate_ids.dart';
import 'src/commands/deploy.dart';
import 'src/commands/generate_release_notes.dart';
import 'src/commands/optimize_images.dart';
import 'src/commands/stage_preview.dart';
import 'src/commands/update_icons.dart';
import 'src/sites.dart';

List<String> _targetDirectories() => [
  'examples',
  'packages',
  for (final site in Site.values) site.directory,
  path.join('tool', 'dash_site'),
];

/// Repository configuration for Flutter website tooling.
final DashSiteConfig flutterDashSiteConfig = DashSiteConfig(
  description: 'Infrastructure tooling for the Flutter websites.',
  sites: [for (final site in Site.values) site.toSiteConfig()],
  defaultSiteName: Site.docs.name,
  rootSentinelPath: path.join('tool', 'dash_site', 'pubspec.yaml'),
  pubGetExecutable: 'flutter',
  verifyFirebaseEmulatorPort: true,
  nonProductionDartDefines: () => [
    if (nonEmpty(Platform.environment['GDP_OAUTH_CLIENT_ID']) case final value?)
      '--dart-define=GDP_OAUTH_CLIENT_ID=$value',
  ],
  formatDirectories: _targetDirectories,
  analyzeMode: AnalyzeMode.perDirectory,
  analyzeDirectories: _targetDirectories,
  testTargets: () {
    final root = verifiedRepositoryRoot(
      path.join('tool', 'dash_site', 'pubspec.yaml'),
    );
    return [
      (path.join('tool', 'dash_site'), 'dart'),
      for (final directory in findRepoDirectoriesWithPubspec(
        flutterDashSiteConfig,
        'packages',
      ))
        if (Directory(path.join(root, directory, 'test')).existsSync())
          (directory, 'dart'),
      for (final site in Site.values)
        if (Directory(path.join(root, site.directory, 'test')).existsSync())
          (site.directory, 'dart'),
      for (final directory in findRepoDirectoriesWithPubspec(
        flutterDashSiteConfig,
        'examples',
      ))
        (directory, 'flutter'),
    ];
  },
  checkAllTasks: (site) => [
    const ['format-dart', '--check'],
    const ['analyze-dart'],
    const ['test-dart'],
    if (site.excerptConfig != null)
      const ['refresh-excerpts', '--fail-on-update', '--dry-run'],
  ],
  invalidSiteError: (siteName) {
    if (siteName == 'blog') {
      return 'The Flutter blog is part of the www site. '
          'Use --site=www instead of --site=blog.';
    }
    return null;
  },
);

/// Flutter-specific commands registered alongside shared commands.
List<Command<int>> get flutterExtraCommands => [
  CheckDuplicateIdsCommand(),
  DeployCommand(),
  GenerateReleaseNotesCommand(),
  OptimizeImagesCommand(),
  StagePreviewCommand(),
  UpdateIconsCommand(),
];

/// Creates the root command runner of the Flutter website tooling.
CommandRunner<int> createDashSiteRunner() => DashSiteCommandRunner(
  flutterDashSiteConfig,
  extraCommands: flutterExtraCommands,
);

/// Default [Transform]s used when refreshing code excerpts in `sites/docs`.
final List<Transform> docsExcerptTransforms = [
  SimpleReplaceTransform(RegExp(r'[\r\n]+$'), ''),
  SimpleReplaceTransform(RegExp(r'\n{3,}'), '\n\n'),
];
