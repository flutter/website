// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:io/io.dart' as io;
import 'package:path/path.dart' as path;

import '../config.dart';
import '../runner.dart';
import '../utils.dart';

/// Builds the configured site in static rendering mode.
final class BuildSiteCommand extends Command<int> {
  static const String _releaseFlag = 'release';

  /// Creates the `build` command.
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
    dashSiteConfig,
    selectedSite,
    productionRelease: argResults.get<bool>(_releaseFlag, false),
  );
}

/// Builds [site] using Jaspr and copies/normalizes its static output.
Future<int> buildSite(
  DashSiteConfig config,
  SiteConfig site, {
  required bool productionRelease,
}) async {
  final root = verifiedRepositoryRoot(config.rootSentinelPath);
  final process = await Process.start(
    Platform.resolvedExecutable,
    [
      'run',
      'jaspr_cli:jaspr',
      'build',
      ...site.jasprBuildArgs,
      '--sitemap-domain=${site.baseUrl}',
      // Exclude secondary Markdown, plain-text, XML, and JSON outputs.
      r'--sitemap-exclude=\.(md|txt|xml|json)$',
      '--dart-define=PRODUCTION=$productionRelease',
      if (!productionRelease) ...config.nonProductionDartDefines(),
    ],
    workingDirectory: path.join(root, site.directory),
    mode: ProcessStartMode.inheritStdio,
  );

  if (await process.exitCode case final processExitCode
      when processExitCode != 0) {
    return processExitCode;
  }

  final jasprOutputPath = path.join(
    root,
    site.jasprOutputDirectory ?? site.buildOutputDirectory,
  );
  if (!Directory(jasprOutputPath).existsSync()) {
    stderr.writeln(
      'Error: Jaspr output directory not found at: $jasprOutputPath',
    );
    return 1;
  }

  final buildOutputDirectoryPath = path.join(root, site.buildOutputDirectory);
  if (!path.equals(jasprOutputPath, buildOutputDirectoryPath)) {
    final outputDir = Directory(buildOutputDirectoryPath);
    if (outputDir.existsSync()) {
      outputDir.deleteSync(recursive: true);
    }
    io.copyPathSync(jasprOutputPath, buildOutputDirectoryPath);
  }

  _move404File(buildOutputDirectoryPath);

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
