// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;

import '../runner.dart';
import '../utils.dart';

/// Starts a local Jaspr development server for the configured site.
final class ServeSiteCommand extends Command<int> {
  /// Creates the `serve` command.
  ServeSiteCommand() {
    argParser.addFlag(
      'release',
      defaultsTo: false,
      help: 'Build with compilers used for release builds instead of dartdevc.',
    );
  }

  @override
  String get description => 'Serve the site locally.';

  @override
  String get name => 'serve';

  @override
  Future<int> run() async {
    final release = argResults!.flag('release');
    final site = selectedSite;

    final root = verifiedRepositoryRoot(dashSiteConfig.rootSentinelPath);

    final process = await Process.start(
      Platform.resolvedExecutable,
      [
        'run',
        'jaspr_cli:jaspr',
        'serve',
        if (site.jasprPort case final port?) '--port=$port',
        ...site.jasprServeArgs,
        '--dart-define=PRODUCTION=false',
        ...dashSiteConfig.nonProductionDartDefines(),
        if (release) '--release',
      ],
      workingDirectory: path.join(root, site.directory),
      runInShell: true,
      mode: ProcessStartMode.inheritStdio,
    );

    return await process.exitCode;
  }
}
