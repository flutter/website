// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:args/command_runner.dart';
import 'package:dash_site_core/dash_site_core.dart';
import 'package:path/path.dart' as path;

import '../dash_site.dart' show docsExcerptTransforms;

/// The sites maintained in this repository.
enum Site {
  /// The Flutter documentation site.
  docs(
    host: 'docs.flutter.dev',
    contentPathSegments: ['src', 'content'],
    firebaseEmulatorPort: 5502,
    defaultFirebaseProjectId: 'flutter-docs-prod',
    supportsCodeExcerpts: true,
  ),

  /// The Flutter marketing site.
  www(
    host: 'flutter.dev',
    contentPathSegments: ['content'],
    firebaseEmulatorPort: 5503,
    defaultFirebaseProjectId: 'flutter-dev-230821',
  );

  const Site({
    required this.host,
    required this.contentPathSegments,
    required this.firebaseEmulatorPort,
    required this.defaultFirebaseProjectId,
    this.supportsCodeExcerpts = false,
  });

  /// The host name where this site is served in production.
  final String host;

  /// The canonical base URL where this site is hosted in production.
  String get baseUrl => 'https://$host';

  /// The path segments for this site's content directory,
  /// relative to the site's [directory].
  final List<String> contentPathSegments;

  /// The hosting emulator port declared in this site's Firebase config.
  ///
  /// The value must match the `emulators.hosting.port` value in
  /// the site's Firebase config (`firebase.json`) file.
  /// Each site needs a unique port so the emulators can run concurrently,
  /// and `5000` must be avoided since AirPlay can use it on macOS.
  final int firebaseEmulatorPort;

  /// The default Firebase project ID for production and staging deploys.
  ///
  /// Commands expose this as an overrideable default so contributors can
  /// deploy the site to their own Firebase projects for testing.
  final String defaultFirebaseProjectId;

  /// Whether this site supports code excerpts managed by `refresh-excerpts`.
  final bool supportsCodeExcerpts;

  /// The directory where this site's content and implementation is located.
  String get directory => path.join('sites', name);

  /// The directory where this site's content is located.
  String get contentDirectory =>
      path.joinAll([directory, ...contentPathSegments]);

  /// The directory where this site's production build output should end up.
  String get buildOutputDirectory => path.join(directory, 'build', 'jaspr');

  /// The location of this site's Firebase config file.
  String get firebaseConfigPath => path.join(directory, 'firebase.json');

  /// Repository path patterns for files that can affect this site's preview.
  ///
  /// Includes staging configuration as well as site build inputs.
  /// GitHub workflow filters are maintained separately for their checks.
  /// Use literals, `*`, and `**`, supported by both GitHub and `package:glob`.
  /// Code excerpts are checked into site content, so changes to `examples/`
  /// alone don't affect the preview build.
  List<String> get previewPathPatterns => [
    'sites/$name/**',
    'sites/*/pubspec_overrides.yaml',
    'packages/dash_site/**',
    'packages/site_shared/**',
    'tool/dash_site/**',
    'cloud_build/**',
    'pubspec.yaml',
    'pubspec_overrides.yaml',
    'pubspec.lock',
    'analysis_options.yaml',
  ];

  /// The ports Jaspr uses when serving this site locally.
  ///
  /// The port is derived from this site's declaration order in [Site] so
  /// that multiple sites can be served concurrently without port conflicts.
  int get jasprPort => _jasprDefaultSitePort + index + 1;

  /// Converts this site definition into a shared [SiteConfig].
  SiteConfig toSiteConfig() => SiteConfig(
    name: name,
    host: host,
    directory: directory,
    buildOutputDirectory: buildOutputDirectory,
    firebaseConfigPath: firebaseConfigPath,
    firebaseEmulatorPort: firebaseEmulatorPort,
    defaultFirebaseProjectId: defaultFirebaseProjectId,
    jasprPort: jasprPort,
    jasprBuildArgs: const [
      '-O4',
      '--extra-js-compiler-option=--no-source-maps',
    ],
    excerptConfig: supportsCodeExcerpts
        ? ExcerptConfig(
            contentDirectory: contentDirectory,
            defaultTransforms: docsExcerptTransforms,
          )
        : null,
  );
}

const int _jasprDefaultSitePort = 8080;

extension CommandSiteResolution<T> on Command<T> {
  /// The [Site] selected with the global `--site` option,
  /// defaulting to [Site.docs].
  Site get selectedFlutterSite {
    if (globalResults?.option(siteOptionName) case final siteName?) {
      return Site.values.byName(siteName);
    }

    return Site.docs;
  }
}
