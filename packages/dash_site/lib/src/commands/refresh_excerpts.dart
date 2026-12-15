// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:excerpter/excerpter.dart';
import 'package:path/path.dart' as path;

import '../config.dart';
import '../runner.dart';
import '../utils.dart';

/// Updates or validates code excerpts embedded in Markdown pages.
final class RefreshExcerptsCommand extends Command<int> {
  static const String _verboseFlag = 'verbose';
  static const String _dryRunFlag = 'dry-run';
  static const String _failOnUpdateFlag = 'fail-on-update';

  /// Creates the `refresh-excerpts` command.
  RefreshExcerptsCommand() {
    argParser.addFlag(
      _verboseFlag,
      defaultsTo: false,
      help: 'Show verbose logging.',
    );
    argParser.addFlag(
      _dryRunFlag,
      defaultsTo: false,
      help: "Don't refresh excerpts, just check if they are up to date.",
    );
    argParser.addFlag(
      _failOnUpdateFlag,
      defaultsTo: false,
      help: 'Fails if updates were needed.',
    );
  }

  @override
  String get description => 'Updates all code excerpts on the site.';

  @override
  String get name => 'refresh-excerpts';

  @override
  Future<int> run() => _refreshExcerpts(
    config: dashSiteConfig,
    site: selectedSite,
    verboseLogging: argResults.get<bool>(_verboseFlag, false),
    dryRun: argResults.get<bool>(_dryRunFlag, false),
    failOnUpdate: argResults.get<bool>(_failOnUpdateFlag, false),
  );
}

Future<int> _refreshExcerpts({
  required DashSiteConfig config,
  required SiteConfig site,
  bool verboseLogging = false,
  bool dryRun = false,
  bool failOnUpdate = false,
}) async {
  final excerptConfig = site.excerptConfig;
  if (excerptConfig == null) {
    stderr.writeln(
      'Error: The ${site.name} site does not support code excerpts.',
    );
    return 1;
  }

  final root = verifiedRepositoryRoot(config.rootSentinelPath);
  final updater = Updater(
    baseSourcePath: path.join(root, 'examples'),
    defaultPlasterContent: '···',
    validTargetExtensions: const {'.md'},
    defaultTransforms: excerptConfig.defaultTransforms,
  );

  print('Running the code excerpt updater...');
  final updateResult = await updater.update(
    path.join(root, excerptConfig.contentDirectory),
    makeUpdates: !dryRun,
  );

  print(
    '\nProcessed ${updateResult.filesVisited} out of '
    '${updateResult.totalFilesToVisit} files: '
    '${updateResult.excerptsNeedingUpdates} out of '
    '${updateResult.excerptsVisited} excerpts visited '
    '${updateResult.madeUpdates ? 'were updated' : 'need to be updated'}.\n',
  );

  final warnings = updateResult.warnings;
  final warningCount = warnings.length;
  final errors = updateResult.errors;
  final errorCount = errors.length;

  if (warningCount > 0 && verboseLogging) {
    print('Warnings:');
    warnings.forEach(print);
    print('');
  }

  if (errorCount > 0) {
    stderr.writeln('Errors:');
    errors.forEach(stderr.writeln);
    stderr.writeln('');
  }

  print('Finished with $errorCount errors and $warningCount warnings!');

  if (errorCount > 0) {
    return 1;
  }

  if (failOnUpdate && updateResult.excerptsNeedingUpdates > 0) {
    stderr.writeln('Error: Excerpts needed updates!');
    return 1;
  }

  return 0;
}
