// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;

import '../runner.dart';
import '../utils.dart';

/// Cleans the Jaspr build cache and generated site output directory.
final class CleanSiteCommand extends Command<int> {
  @override
  String get description => 'Clean the site output folder and tooling.';

  @override
  String get name => 'clean';

  @override
  Future<int> run() async {
    print('Cleaning the Jaspr setup...');

    final site = selectedSite;
    final root = verifiedRepositoryRoot(dashSiteConfig.rootSentinelPath);

    final process = await Process.start(
      Platform.resolvedExecutable,
      ['run', 'jaspr_cli:jaspr', 'clean', '--kill'],
      workingDirectory: path.join(root, site.directory),
      mode: ProcessStartMode.inheritStdio,
    );

    final processExitCode = await process.exitCode;

    print('Cleaning the site output directory...');
    final outputDirectory = Directory(
      path.join(root, site.buildOutputDirectory),
    );
    if (outputDirectory.existsSync()) {
      outputDirectory.deleteSync(recursive: true);
    }

    return processExitCode;
  }
}
