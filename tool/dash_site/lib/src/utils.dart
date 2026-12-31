// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';
import 'dart:isolate';

import 'package:args/args.dart';
import 'package:path/path.dart' as path;

import 'sites.dart';

/// The root path of the website repository.
final String repositoryRoot = () {
  final packageConfigPath = path.fromUri(Isolate.packageConfigSync);
  final maybeRoot = path.dirname(path.dirname(packageConfigPath));

  // Verify this is the website repository by checking
  // the dash_site tool exists where expected.
  final dashSitePubspec = path.join(
    maybeRoot,
    'tool',
    'dash_site',
    'pubspec.yaml',
  );
  if (!File(dashSitePubspec).existsSync()) {
    throw StateError('Try running the tool from the root directory.');
  }

  return maybeRoot;
}();

final bool _runningInCi = Platform.environment['CI'] == 'true';

void groupStart(String text) {
  if (_runningInCi) {
    print('::group::$text');
  } else {
    print('');
  }
}

void groupEnd() {
  if (_runningInCi) {
    print('::endgroup::');
  }
}

int runPubGetIfNecessary(String directory) {
  final pubGetOutput = Process.runSync('flutter', const [
    'pub',
    'get',
  ], workingDirectory: directory);

  if (pubGetOutput.exitCode != 0) {
    final normalOutput = pubGetOutput.stdout.toString();
    final errorOutput = pubGetOutput.stderr.toString();

    stderr.write(normalOutput);
    stderr.write(errorOutput);
    stderr.writeln('Error: Pub get in $directory failed.');
    return 1;
  }

  return 0;
}

/// Returns the existing build output directory of [site],
/// for commands that check a previously built site.
///
/// If the site hasn't been built yet, writes an error to stderr
/// that explains how to build it, and returns `null`.
Directory? findBuildOutputDirectory(Site site) {
  final directory = Directory(
    path.join(repositoryRoot, site.buildOutputDirectory),
  );
  if (directory.existsSync()) return directory;

  stderr.writeln(
    'Error: Build output not found at ${site.buildOutputDirectory}. '
    'Run `dart run dash_site --site=${site.name} build` first.',
  );
  return null;
}

/// Lists the generated HTML files in [buildOutputDirectory],
/// including those in nested directories.
List<File> listHtmlFiles(Directory buildOutputDirectory) => buildOutputDirectory
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => path.extension(file.path) == '.html')
    .toList(growable: false);

/// Returns [value] if it is non-null and non-empty, otherwise `null`.
String? nonEmpty(String? value) {
  if (value == null || value.isEmpty) return null;
  return value;
}

/// Additional `--dart-define` arguments forwarded from process environment
/// variables for non-production site builds and local dev servers.
List<String> nonProductionDartDefines() {
  final docsBaseUrl =
      nonEmpty(Platform.environment['DOCS_BASE_URL']) ??
      (_runningInCi ? null : 'http://localhost:${Site.docs.jasprPort}');
  final docsPagefindUrl =
      nonEmpty(Platform.environment['DOCS_PAGEFIND_URL']) ??
      (docsBaseUrl != null ? '$docsBaseUrl/pagefind/' : null);
  final wwwBaseUrl =
      nonEmpty(Platform.environment['WWW_BASE_URL']) ??
      (_runningInCi ? null : 'http://localhost:${Site.www.jasprPort}');
  final wwwPagefindUrl =
      nonEmpty(Platform.environment['WWW_PAGEFIND_URL']) ??
      (wwwBaseUrl != null ? '$wwwBaseUrl/pagefind/' : null);
  final dartBaseUrl = nonEmpty(Platform.environment['DART_BASE_URL']);
  final dartPagefindUrl =
      nonEmpty(Platform.environment['DART_PAGEFIND_URL']) ??
      (dartBaseUrl != null ? '$dartBaseUrl/pagefind/' : null);

  return [
    if (nonEmpty(Platform.environment['GDP_OAUTH_CLIENT_ID']) case final value?)
      '--dart-define=GDP_OAUTH_CLIENT_ID=$value',
    if (docsBaseUrl != null) '--dart-define=DOCS_BASE_URL=$docsBaseUrl',
    if (docsPagefindUrl != null)
      '--dart-define=DOCS_PAGEFIND_URL=$docsPagefindUrl',
    if (wwwBaseUrl != null) '--dart-define=WWW_BASE_URL=$wwwBaseUrl',
    if (wwwPagefindUrl != null)
      '--dart-define=WWW_PAGEFIND_URL=$wwwPagefindUrl',
    if (dartBaseUrl != null) '--dart-define=DART_BASE_URL=$dartBaseUrl',
    if (dartPagefindUrl != null)
      '--dart-define=DART_PAGEFIND_URL=$dartPagefindUrl',
  ];
}

extension ArgResultExtensions on ArgResults? {
  /// Assuming its type is [T], get the value specified for
  /// the argument named [key], or the [defaultValue] if not specified.
  T get<T>(String key, T defaultValue) => this?[key] as T? ?? defaultValue;
}

/// A collection of the paths of all Dart projects with
/// a pubspec.yaml file in the `/examples` directory,
/// excluding ones in hidden directories.
final List<String> exampleProjectDirectories = findNestedDirectoriesWithPubspec(
  Directory('examples'),
  skipHidden: true,
)..sort();

List<String> findNestedDirectoriesWithPubspec(
  Directory rootDirectory, {
  Set<String> skipPaths = const {},
  bool skipHidden = true,
}) {
  final normalizedPath = path.normalize(rootDirectory.path);

  // Base case: Doesn't exist, skipped, or hidden.
  if (skipPaths.contains(normalizedPath) ||
      (skipHidden && path.basename(normalizedPath).startsWith('.')) ||
      !rootDirectory.existsSync()) {
    return const <String>[];
  }

  final directoriesWithPubspec = <String>[];

  for (final entity in rootDirectory.listSync()) {
    if (entity is Directory) {
      // If this entity is a direct, recurse in to it
      // to find any pubspec files.
      directoriesWithPubspec.addAll(
        findNestedDirectoriesWithPubspec(
          entity,
          skipPaths: skipPaths,
          skipHidden: skipHidden,
        ),
      );
    } else if (entity is File && path.basename(entity.path) == 'pubspec.yaml') {
      // If the directory has a pubspec.yaml file, this directory counts.
      directoriesWithPubspec.add(normalizedPath);
    }
  }

  return directoriesWithPubspec;
}
