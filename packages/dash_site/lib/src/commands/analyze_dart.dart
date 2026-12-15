// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;

import '../config.dart';
import '../runner.dart';
import '../utils.dart';

/// Runs `dart analyze` across the repository or configured subdirectories.
final class AnalyzeDartCommand extends Command<int> {
  static const String _verboseFlag = 'verbose';

  /// Creates the `analyze-dart` command.
  AnalyzeDartCommand() {
    argParser.addFlag(
      _verboseFlag,
      defaultsTo: false,
      help: 'Show verbose logging.',
    );
  }

  @override
  String get description => 'Run analysis on the site infra and examples.';

  @override
  String get name => 'analyze-dart';

  @override
  Future<int> run() async => analyzeDart(
    dashSiteConfig,
    verboseLogging: argResults.get<bool>(_verboseFlag, false),
  );
}

/// Runs Dart static analysis according to [config].
int analyzeDart(DashSiteConfig config, {bool verboseLogging = false}) {
  final root = verifiedRepositoryRoot(config.rootSentinelPath);

  if (!verboseLogging) {
    print('Analyzing code...');
  }

  if (config.analyzeMode == AnalyzeMode.workspaceRoot) {
    final analyzeOutput = Process.runSync(Platform.resolvedExecutable, const [
      'analyze',
    ], workingDirectory: root);
    stdout.write(analyzeOutput.stdout);
    if (analyzeOutput.exitCode != 0) {
      stderr.write(analyzeOutput.stderr);
      stderr.writeln('Error: Analysis failed.');
      return 1;
    }
    print('No issues found while analyzing!');
    return 0;
  }

  for (final directory in config.analyzeDirectories()) {
    final resolvedDirectory = path.isAbsolute(directory)
        ? directory
        : path.join(root, directory);

    if (verboseLogging) {
      print("Analyzing code in '$directory' directory...");
    }

    if (runPubGetIfNecessary(
          resolvedDirectory,
          executable: config.pubGetExecutable,
        )
        case final pubGetResult when pubGetResult != 0) {
      return pubGetResult;
    }

    final analyzeOutput = Process.runSync(Platform.resolvedExecutable, const [
      'analyze',
      '.',
    ], workingDirectory: resolvedDirectory);

    if (analyzeOutput.exitCode != 0) {
      stderr.write(analyzeOutput.stdout);
      stderr.write(analyzeOutput.stderr);
      stderr.writeln("Error: Analysis on '$directory' directory failed.");
      return 1;
    } else if (verboseLogging) {
      print("Successfully analyzed code in '$directory' directory!");
    }
  }

  print('No issues found while analyzing!');
  return 0;
}
