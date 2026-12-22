// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';

import '../config.dart';
import '../runner.dart';
import '../utils.dart';

/// Formats or verifies formatting of Dart code across the repository.
final class FormatDartCommand extends Command<int> {
  static const String _checkFlag = 'check';

  /// Creates the `format-dart` command.
  FormatDartCommand() {
    argParser.addFlag(
      _checkFlag,
      defaultsTo: false,
      help: 'Just check the formatting, do not update.',
    );
  }

  @override
  String get description =>
      'Format or check formatting of the site '
      'examples and tools.';

  @override
  String get name => 'format-dart';

  @override
  Future<int> run() async => formatDart(
    dashSiteConfig,
    justCheck: argResults.get<bool>(_checkFlag, false),
  );
}

/// Runs `dart format` across configured directories using [config].
int formatDart(
  DashSiteConfig config, {
  bool justCheck = false,
  String? workingDirectory,
  List<String>? directories,
}) {
  final resolvedWorkingDirectory =
      workingDirectory ?? verifiedRepositoryRoot(config.rootSentinelPath);
  final directoriesToFormat = directories ?? config.formatDirectories();
  final experiments = config.formatExperiments;

  final dartFormatOutput = Process.runSync(Platform.resolvedExecutable, [
    'format',
    if (justCheck) ...['-o', 'none'],
    if (experiments.isNotEmpty) '--enable-experiment=${experiments.join(',')}',
    ...directoriesToFormat,
  ], workingDirectory: resolvedWorkingDirectory);

  final normalOutput = dartFormatOutput.stdout.toString();
  final errorOutput = dartFormatOutput.stderr.toString();

  stdout.write(normalOutput);

  if (dartFormatOutput.exitCode != 0) {
    stderr.writeln('Error: Failed to run dart format:');
    stderr.write(errorOutput);
    return 1;
  }

  if (justCheck && !normalOutput.contains('(0 changed)')) {
    stderr.writeln('Error: Some files needed to be formatted!');
    return 1;
  }

  return 0;
}
