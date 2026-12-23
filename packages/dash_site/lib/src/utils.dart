// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';
import 'dart:isolate';

import 'package:args/args.dart';
import 'package:path/path.dart' as path;

import 'config.dart';

/// The root path of the repository containing the active package config,
/// falling back to the current working directory when unavailable.
final String repositoryRoot = () {
  final packageConfig = Isolate.packageConfigSync;
  if (packageConfig != null) {
    return path.dirname(path.dirname(path.fromUri(packageConfig)));
  }
  return Directory.current.path;
}();

/// Verifies that [repositoryRoot] contains [sentinelPath] and returns it.
String verifiedRepositoryRoot(String sentinelPath) {
  final sentinelFile = File(path.join(repositoryRoot, sentinelPath));
  if (!sentinelFile.existsSync()) {
    throw StateError('Try running the tool from the root directory.');
  }
  return repositoryRoot;
}

/// Whether the current process is running in a CI environment.
final bool runningInCi = Platform.environment['CI'] == 'true';

/// Starts a collapsible log group in CI, or prints a blank line locally.
void groupStart(String text) {
  if (runningInCi) {
    print('::group::$text');
  } else {
    print('');
  }
}

/// Ends the current collapsible log group in CI.
void groupEnd() {
  if (runningInCi) {
    print('::endgroup::');
  }
}

/// Runs `pub get` in [directory] using [executable] and returns its exit code.
int runPubGetIfNecessary(String directory, {String executable = 'dart'}) {
  final pubGetOutput = Process.runSync(executable, const [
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
Directory? findBuildOutputDirectory(DashSiteConfig config, SiteConfig site) {
  final directory = Directory(
    path.join(
      verifiedRepositoryRoot(config.rootSentinelPath),
      site.buildOutputDirectory,
    ),
  );
  if (directory.existsSync()) return directory;

  final siteFlag = config.hasMultipleSites ? '--site=${site.name} ' : '';
  stderr.writeln(
    'Error: Build output not found at ${site.buildOutputDirectory}. '
    'Run `dart run dash_site ${siteFlag}build` first.',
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

/// Returns [value] if it contains non-whitespace characters, otherwise `null`.
String? nonEmpty(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  return value;
}

/// Finds sorted nested directories within [directory] containing a
/// `pubspec.yaml`, skipping hidden directories.
List<String> findNestedDirectoriesWithPubspec(Directory directory) {
  final directories = _collectPubspecDirectories(directory).toList()..sort();
  return directories;
}

Iterable<String> _collectPubspecDirectories(Directory directory) sync* {
  final normalizedPath = path.normalize(directory.path);
  if (!directory.existsSync() ||
      path.basename(normalizedPath).startsWith('.')) {
    return;
  }

  for (final entity in directory.listSync()) {
    if (entity is! Directory) continue;

    final dirName = path.basename(entity.path);
    if (dirName.startsWith('.')) continue;

    final pubspec = File(path.join(entity.path, 'pubspec.yaml'));
    if (pubspec.existsSync()) {
      yield entity.path;
    } else {
      yield* _collectPubspecDirectories(entity);
    }
  }
}

/// Finds sorted repository-relative directories within [relativePath]
/// containing a `pubspec.yaml`, using [config]'s verified repository root.
List<String> findRepoDirectoriesWithPubspec(
  DashSiteConfig config,
  String relativePath,
) {
  final root = verifiedRepositoryRoot(config.rootSentinelPath);
  final target = Directory(path.join(root, relativePath));
  return [
    for (final dir in findNestedDirectoriesWithPubspec(target))
      path.relative(dir, from: root),
  ];
}

/// Convenience accessors on nullable [ArgResults].
extension ArgResultExtensions on ArgResults? {
  /// Assuming its type is [T], get the value specified for
  /// the argument named [key], or the [defaultValue] if not specified.
  T get<T>(String key, T defaultValue) => this?[key] as T? ?? defaultValue;

  /// Assuming its type is [T], get the value specified for
  /// the argument named [key], throwing if missing.
  T getOrThrow<T>(String key) {
    if (this?[key] case final T result) {
      return result;
    }
    throw StateError('Missing expected argument $key.');
  }
}
