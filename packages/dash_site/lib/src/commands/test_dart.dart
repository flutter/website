// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;

import '../config.dart';
import '../runner.dart';
import '../utils.dart';

/// Runs unit and widget tests across configured targets.
final class TestDartCommand extends Command<int> {
  static const String _verboseFlag = 'verbose';

  /// Creates the `test-dart` command.
  TestDartCommand() {
    argParser.addFlag(
      _verboseFlag,
      defaultsTo: false,
      help: 'Show verbose logging.',
    );
  }

  @override
  String get description => 'Run tests on the sites, site infra, and examples.';

  @override
  String get name => 'test-dart';

  @override
  Future<int> run() => _testDart(
    dashSiteConfig,
    verboseLogging: argResults.get<bool>(_verboseFlag, false),
  );
}

Future<int> _testDart(
  DashSiteConfig config, {
  bool verboseLogging = false,
}) async {
  final root = verifiedRepositoryRoot(config.rootSentinelPath);
  print('Testing code...');

  final failedTests = <String>[];
  for (final (directory, executable) in config.testTargets()) {
    final resolvedDirectory = path.isAbsolute(directory)
        ? directory
        : path.join(root, directory);

    if (config.runPubGetBeforeTest) {
      if (runPubGetIfNecessary(
            resolvedDirectory,
            executable: config.pubGetExecutable,
          )
          case final pubGetResult when pubGetResult != 0) {
        return pubGetResult;
      }
    }

    final passed = await testsPassInDirectory(
      resolvedDirectory,
      verboseLogging,
      executable: executable,
    );
    if (!passed) {
      failedTests.add(directory);
      if (config.testFailFast) {
        stderr.writeln('\nError: Tests failed in $directory!');
        return 1;
      }
    }
  }

  if (failedTests.isNotEmpty) {
    stderr.writeln('\nError: ${failedTests.length} tests failed!');
    return 1;
  }

  print('All tests passed successfully!');
  return 0;
}

/// Runs tests in [directory] using [executable] and returns whether they pass.
Future<bool> testsPassInDirectory(
  String directory,
  bool verboseLogging, {
  String executable = 'dart',
}) async {
  if (verboseLogging) {
    print('Testing code in $directory with $executable test...');
  }

  final testOutput = await Process.run(executable, const [
    'test',
    '--reporter',
    'expanded',
  ], workingDirectory: directory);

  if (testOutput.exitCode != 0) {
    final normalOutput = testOutput.stdout.toString();
    final errorOutput = testOutput.stderr.toString();

    if (!errorOutput.contains('No test') &&
        !normalOutput.contains('No test files were passed') &&
        !normalOutput.contains('Could not find package `test`') &&
        !normalOutput.contains('No tests were') &&
        !errorOutput.contains(RegExp(r'Test directory.*not found'))) {
      stderr.write(normalOutput);
      stderr.writeln('Tests in $directory failed:');
      stderr.write(errorOutput);
      return false;
    }

    if (verboseLogging) {
      print('No tests found or ran in $directory.');
    }
  } else if (verboseLogging) {
    print('All tests passed in $directory.');
  }

  return true;
}
