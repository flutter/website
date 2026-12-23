// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:io/io.dart' show copyPathSync;
import 'package:path/path.dart' as path;

import '../sites.dart';
import '../utils.dart';

final class ServeSiteCommand extends Command<int> {
  @override
  String get description => 'Serve the site locally.';

  @override
  String get name => 'serve';

  ServeSiteCommand() {
    argParser.addFlag(
      'release',
      defaultsTo: false,
      help: 'Build with compilers used for release builds instead of dartdevc.',
    );
  }

  @override
  Future<int> run() async {
    final release = argResults!.flag('release');
    final selectedSite = this.selectedSite;

    _syncDevPagefindBundle(selectedSite);

    final process = await Process.start(
      Platform.resolvedExecutable,
      [
        'run',
        'jaspr_cli:jaspr',
        'serve',
        '--port=${selectedSite.jasprPort}',
        '--dart-define=PRODUCTION=false',
        ...nonProductionDartDefines(),
        if (release) '--release',
      ],
      workingDirectory: selectedSite.directory,
      runInShell: true,
      mode: ProcessStartMode.inheritStdio,
    );

    final processExitCode = await process.exitCode;
    return processExitCode;
  }

  /// Copies a previously built Pagefind bundle into `web/pagefind` so
  /// local `jaspr serve` sessions can exercise live search.
  void _syncDevPagefindBundle(Site site) {
    final builtBundle = Directory(
      path.join(repositoryRoot, site.buildOutputDirectory, 'pagefind'),
    );
    if (!builtBundle.existsSync()) return;

    final devBundle = Directory(
      path.join(repositoryRoot, site.directory, 'web', 'pagefind'),
    );
    if (devBundle.existsSync()) {
      devBundle.deleteSync(recursive: true);
    }
    copyPathSync(builtBundle.path, devBundle.path);
  }
}
