// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:io/io.dart' as io;

import 'commands/analyze_dart.dart';
import 'commands/build.dart';
import 'commands/check_all.dart';
import 'commands/check_link_references.dart';
import 'commands/check_links.dart';
import 'commands/clean.dart';
import 'commands/format_dart.dart';
import 'commands/refresh_excerpts.dart';
import 'commands/serve.dart';
import 'commands/test_dart.dart';
import 'commands/verify_firebase_json.dart';
import 'config.dart';

/// Name of the global `--site` option when multiple sites are configured.
const String siteOptionName = 'site';

/// Shared command runner for `dash_site` CLIs.
final class DashSiteCommandRunner extends CommandRunner<int> {
  /// Creates a command runner configured by [config] and [extraCommands].
  DashSiteCommandRunner(
    this.config, {
    List<Command<int>> extraCommands = const [],
  }) : super('dart run dash_site', config.description) {
    if (config.hasMultipleSites) {
      argParser.addOption(
        siteOptionName,
        defaultsTo: config.defaultSite.name,
        valueHelp: config.sites.map((site) => site.name).join('|'),
        help: 'The site to operate on.',
      );
    }

    addCommand(AnalyzeDartCommand());
    addCommand(BuildSiteCommand());
    addCommand(CheckAllCommand());
    addCommand(CheckLinksCommand());
    addCommand(CheckLinkReferencesCommand());
    addCommand(CleanSiteCommand());
    addCommand(FormatDartCommand());
    addCommand(RefreshExcerptsCommand());
    addCommand(ServeSiteCommand());
    addCommand(TestDartCommand());
    addCommand(VerifyFirebaseJsonCommand());

    for (final command in extraCommands) {
      addCommand(command);
    }
  }

  /// Repository configuration for this runner.
  final DashSiteConfig config;

  @override
  ArgResults parse(Iterable<String> args) {
    final results = super.parse(args);

    if (config.hasMultipleSites) {
      final siteName = results.option(siteOptionName);
      if (siteName != null && config.findSite(siteName) == null) {
        final customError = config.invalidSiteError?.call(siteName);
        if (customError != null) {
          usageException(customError);
        }
        usageException(
          'Invalid option value "$siteName" for "--$siteOptionName". '
          'Valid options: ${config.sites.map((site) => site.name).join(', ')}.',
        );
      }
    }

    return results;
  }
}

/// Runs the shared `dash_site` CLI with standard exit-code and error handling.
///
/// If [requiredRootSentinelDirectory] is provided, verifies that it exists in
/// the current working directory before executing commands.
Future<int> runDashSite(
  DashSiteConfig config,
  List<String> args, {
  List<Command<int>> extraCommands = const [],
  String? requiredRootSentinelDirectory,
}) async {
  if (requiredRootSentinelDirectory != null &&
      !Directory(requiredRootSentinelDirectory).existsSync()) {
    stderr.writeln('Must be run from the root of the repository!');
    return 1;
  }

  final runner = DashSiteCommandRunner(config, extraCommands: extraCommands);
  try {
    final result = await runner
        .run(args)
        .whenComplete(io.sharedStdIn.terminate);
    return result is int ? result : 0;
  } on UsageException catch (e) {
    stderr.writeln(e);
    return 64;
  } catch (e, stackTrace) {
    stderr.writeln(e);
    stderr.writeln(stackTrace);
    return 1;
  }
}

/// Helper getters for commands registered on [DashSiteCommandRunner].
extension DashSiteCommandExtensions on Command<int> {
  /// The repository configuration of the owning [DashSiteCommandRunner].
  DashSiteConfig get dashSiteConfig {
    final runner = this.runner;
    if (runner is! DashSiteCommandRunner) {
      throw StateError(
        '$runtimeType must be run inside a DashSiteCommandRunner.',
      );
    }
    return runner.config;
  }

  /// The selected [SiteConfig] resolved from `--site` or the repository
  /// default.
  SiteConfig get selectedSite {
    final config = dashSiteConfig;
    if (!config.hasMultipleSites) {
      return config.defaultSite;
    }

    final siteName = globalResults?.option(siteOptionName);
    if (siteName == null) {
      return config.defaultSite;
    }
    return config.findSite(siteName) ??
        (throw StateError('Unknown site "$siteName".'));
  }
}
