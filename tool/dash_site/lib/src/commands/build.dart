// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;

import '../pagefind.dart';
import '../sites.dart';
import '../utils.dart';

final class BuildSiteCommand extends Command<int> {
  static const String _releaseFlag = 'release';

  BuildSiteCommand() {
    argParser.addFlag(
      _releaseFlag,
      defaultsTo: false,
      help:
          'Build a production release of the site. '
          'Optimizes site resources.',
    );
  }

  @override
  String get description => 'Build the site.';

  @override
  String get name => 'build';

  @override
  Future<int> run() => buildSite(
    selectedSite,
    productionRelease: argResults.get<bool>(_releaseFlag, false),
  );
}

Future<int> buildSite(Site site, {required bool productionRelease}) async {
  // Remove any stale dev Pagefind bundle copied into `web/pagefind` by `serve`
  // so old chunk hashes do not accumulate in the production output.
  final staleDevBundle = Directory(
    path.join(repositoryRoot, site.directory, 'web', 'pagefind'),
  );
  if (staleDevBundle.existsSync()) {
    staleDevBundle.deleteSync(recursive: true);
  }

  final process = await Process.start(
    Platform.resolvedExecutable,
    [
      'run',
      'jaspr_cli:jaspr',
      'build',
      '-O4',
      '--extra-js-compiler-option=--no-source-maps',
      '--sitemap-domain=${site.baseUrl}',
      // Exclude secondary Markdown, plain-text, XML, and JSON outputs.
      r'--sitemap-exclude=\.(md|txt|xml|json)$',
      '--dart-define=PRODUCTION=$productionRelease',
      if (!productionRelease) ...nonProductionDartDefines(),
    ],
    workingDirectory: site.directory,
    mode: ProcessStartMode.inheritStdio,
  );

  if (await process.exitCode case final processExitCode
      when processExitCode != 0) {
    return processExitCode;
  }

  final buildOutputDirectoryPath = path.join(
    repositoryRoot,
    site.buildOutputDirectory,
  );
  if (!Directory(buildOutputDirectoryPath).existsSync()) {
    stderr.writeln(
      'Error: Jaspr output directory not found at: '
      '$buildOutputDirectoryPath',
    );
    return 1;
  }

  _move404File(buildOutputDirectoryPath);

  final existingOutputBundle = Directory(
    path.join(buildOutputDirectoryPath, 'pagefind'),
  );
  if (existingOutputBundle.existsSync()) {
    existingOutputBundle.deleteSync(recursive: true);
  }

  if (await buildPagefindIndex(site, buildOutputDirectoryPath)
      case final pagefindExitCode when pagefindExitCode != 0) {
    return pagefindExitCode;
  }

  return 0;
}

/// Moves the 404 file to the location expected by Firebase hosting.
void _move404File(String siteOutputDirectoryPath) {
  final initial404Directory = path.join(siteOutputDirectoryPath, '404');
  final original404File = File(path.join(initial404Directory, 'index.html'));
  if (original404File.existsSync()) {
    // If the 404 is in its own directory,
    // copy the 404.html file to the root of the output directory.
    original404File.copySync(path.join(siteOutputDirectoryPath, '404.html'));
    Directory(initial404Directory).deleteSync(recursive: true);
  }
}
