// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';

import '../runner.dart';
import '../utils.dart';

/// Runs the configured suite of repository verification commands.
final class CheckAllCommand extends Command<int> {
  @override
  String get description => 'Run all code related tests and validation.';

  @override
  String get name => 'check-all';

  @override
  Future<int> run() async {
    final config = dashSiteConfig;
    final site = selectedSite;
    final root = verifiedRepositoryRoot(config.rootSentinelPath);
    final verificationTasks = config.checkAllTasks(site);

    var seenFailure = false;

    for (final task in verificationTasks) {
      groupStart(task.first);
      final process = await Process.start(Platform.resolvedExecutable, [
        'run',
        'dash_site',
        if (config.hasMultipleSites) '--$siteOptionName=${site.name}',
        ...task,
      ], workingDirectory: root);
      await stdout.addStream(process.stdout);
      await stderr.addStream(process.stderr);
      final processExitCode = await process.exitCode;
      if (processExitCode != 0) {
        seenFailure = true;
      }
      groupEnd();
    }

    return seenFailure ? 1 : 0;
  }
}
