// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:excerpter/excerpter.dart';

/// Configuration for refreshing code excerpts in a site.
final class ExcerptConfig {
  /// Creates excerpt configuration for a site.
  const ExcerptConfig({
    required this.contentDirectory,
    this.defaultTransforms = const [],
  });

  /// The content directory relative to the repository root.
  final String contentDirectory;

  /// Default transforms applied by [Updater] for this site.
  final List<Transform> defaultTransforms;
}

/// Configuration for a single site managed by `dash_site`.
final class SiteConfig {
  /// Creates site configuration for `dash_site`.
  const SiteConfig({
    required this.name,
    required this.host,
    required this.directory,
    required this.buildOutputDirectory,
    this.jasprOutputDirectory,
    required this.firebaseConfigPath,
    String? firebaseWorkingDirectory,
    required this.firebaseEmulatorPort,
    required this.defaultFirebaseProjectId,
    this.jasprPort,
    this.jasprBuildArgs = const [],
    this.jasprServeArgs = const [],
    this.excerptConfig,
  }) : firebaseWorkingDirectory = firebaseWorkingDirectory ?? directory;

  /// Short CLI name for the site (for example, `'docs'`, `'www'`, or `'site'`).
  final String name;

  /// Canonical production hostname (for example, `'docs.flutter.dev'`).
  final String host;

  /// Base production URL derived from [host].
  String get baseUrl => 'https://$host';

  /// Directory containing the site's Dart package relative to the repo root.
  final String directory;

  /// Final built output directory relative to the repository root.
  final String buildOutputDirectory;

  /// Directory where `jaspr build` writes its output, if different from
  /// [buildOutputDirectory].
  final String? jasprOutputDirectory;

  /// Path to the site's `firebase.json` relative to the repository root.
  final String firebaseConfigPath;

  /// Working directory for Firebase emulator commands relative to the
  /// repo root.
  final String firebaseWorkingDirectory;

  /// Port used by the local Firebase hosting emulator.
  final int firebaseEmulatorPort;

  /// Default Firebase project ID passed to the hosting emulator.
  final String defaultFirebaseProjectId;

  /// Port for `jaspr serve`, or `null` to use Jaspr's default.
  final int? jasprPort;

  /// Extra arguments passed to `jaspr build`.
  final List<String> jasprBuildArgs;

  /// Extra arguments passed to `jaspr serve`.
  final List<String> jasprServeArgs;

  /// Code excerpt configuration for this site, or `null` if unsupported.
  final ExcerptConfig? excerptConfig;
}

/// How `analyze-dart` analyzes targets in a repository.
enum AnalyzeMode {
  /// Runs `pub get` and `dart analyze .` in each configured directory.
  perDirectory,

  /// Runs a single `dart analyze` at the repository root.
  workspaceRoot,
}

/// Repository-level configuration for `DashSiteCommandRunner`.
final class DashSiteConfig {
  /// Creates repository-level configuration for `DashSiteCommandRunner`.
  const DashSiteConfig({
    required this.description,
    required this.sites,
    this.defaultSiteName,
    required this.rootSentinelPath,
    this.pubGetExecutable = 'dart',
    this.verifyFirebaseEmulatorPort = true,
    this.nonProductionDartDefines = _emptyDefines,
    this.formatExperiments = const [],
    required this.formatDirectories,
    this.analyzeMode = AnalyzeMode.perDirectory,
    this.analyzeDirectories = _emptyStrings,
    required this.testTargets,
    this.testFailFast = false,
    this.runPubGetBeforeTest = false,
    required this.checkAllTasks,
    this.invalidSiteError,
  });

  /// Description shown in `dash_site --help`.
  final String description;

  /// Sites configured in this repository.
  ///
  /// When more than one site is configured, `--site` is registered as a
  /// global option.
  final List<SiteConfig> sites;

  /// Default `--site` value when multiple sites are configured.
  final String? defaultSiteName;

  /// Relative path checked to verify the repository root.
  final String rootSentinelPath;

  /// Executable used by `runPubGetIfNecessary` (`'flutter'` or `'dart'`).
  final String pubGetExecutable;

  /// Whether `verify-firebase-json` checks `emulators.hosting.port`.
  final bool verifyFirebaseEmulatorPort;

  /// Extra `--dart-define` flags for non-production builds and `serve`.
  final List<String> Function() nonProductionDartDefines;

  /// `--enable-experiment` flags passed to `dart format`.
  final List<String> formatExperiments;

  /// Returns directories to format or check with `format-dart`.
  final List<String> Function() formatDirectories;

  /// Strategy used by `analyze-dart`.
  final AnalyzeMode analyzeMode;

  /// Returns directories to analyze when [analyzeMode] is
  /// [AnalyzeMode.perDirectory].
  final List<String> Function() analyzeDirectories;

  /// Returns `(directory, executable)` pairs for `test-dart`.
  final List<(String directory, String executable)> Function() testTargets;

  /// Whether `test-dart` stops on the first failing target.
  final bool testFailFast;

  /// Whether `test-dart` runs `pub get` before each target.
  final bool runPubGetBeforeTest;

  /// Returns `dash_site` subcommand argument lists to run in `check-all`.
  final List<List<String>> Function(SiteConfig site) checkAllTasks;

  /// Optional custom error message for an invalid `--site` value.
  final String? Function(String siteName)? invalidSiteError;

  /// Whether more than one site is configured in this repository.
  bool get hasMultipleSites => sites.length > 1;

  /// The default [SiteConfig] for this repository.
  SiteConfig get defaultSite {
    if (sites.isEmpty) {
      throw StateError('DashSiteConfig.sites must not be empty.');
    }
    if (defaultSiteName == null) {
      return sites.first;
    }
    return findSite(defaultSiteName!) ??
        (throw StateError(
          'Unknown defaultSiteName "$defaultSiteName" in DashSiteConfig.',
        ));
  }

  /// Returns the [SiteConfig] named [name], or `null` if not configured.
  SiteConfig? findSite(String name) {
    for (final site in sites) {
      if (site.name == name) return site;
    }
    return null;
  }
}

List<String> _emptyDefines() => const [];
List<String> _emptyStrings() => const [];
