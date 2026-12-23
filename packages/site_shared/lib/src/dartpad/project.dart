// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:jaspr/server.dart' show kGenerateMode;
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';
import 'package:yaml_writer/yaml_writer.dart';

import '../utils/asset_content_hash.dart';

/// Builds standalone projects for the DartPad code blocks on one page.
final class DartPadProjects {
  const DartPadProjects(
    this._pagePath, {
    this.outputDirectory = kGenerateMode ? 'build/jaspr' : null,
  });

  /// The source path used in dependency errors.
  final String _pagePath;

  /// The root of the static site, or `null` to embed archives as data URLs.
  final String? outputDirectory;

  /// Matches a package name without its version or other descriptor.
  static final RegExp _packageNamePattern = RegExp(r'^[a-z_][a-z0-9_]*$');

  /// Packages [source] with the code block's explicit [dependencies].
  ///
  /// Returns the archive URL and the file to open in DartPad.
  /// Flutter projects use DartPad's default entrypoint, `lib/main.dart`,
  /// so their `file` is `null`.
  ///
  /// Throws a [YamlException] for malformed YAML and a [StateError] for a
  /// missing map, invalid package name, or incorrect Flutter SDK declaration.
  ({String archive, String? file}) build(
    String source, {
    required String? dependencies,
  }) {
    final packages = _parseDependencies(dependencies);
    final isFlutter = packages.containsKey('flutter');
    final file = isFlutter ? 'lib/main.dart' : 'bin/main.dart';
    final pubspec = YamlWriter(allowUnquotedStrings: true).write({
      'name': 'dartpad_example',
      // Keep the SDK constraint in sync with `examples/pubspec.yaml`.
      'environment': {'sdk': '^3.14.0'},
      if (packages.isNotEmpty) 'dependencies': packages,
      if (isFlutter) 'flutter': {'uses-material-design': true},
    });

    return (
      archive: _archiveUrl({file: source, 'pubspec.yaml': pubspec}),
      file: isFlutter ? null : file,
    );
  }

  /// Returns a gzip-compressed tar archive of [files] as a data URL in
  /// development or a site-relative URL in a static build.
  String _archiveUrl(Map<String, String> files) {
    final tar = Archive();
    for (final MapEntry(:key, :value) in files.entries) {
      // Identical projects should produce the same bytes on every build.
      tar.add(ArchiveFile.string(key, value)..lastModTime = 0);
    }
    final bytes = GZipCodec(level: 9).encode(TarEncoder().encodeBytes(tar));
    final directory = outputDirectory;
    if (directory == null) {
      return Uri.dataFromBytes(bytes, mimeType: 'application/gzip').toString();
    }

    // Derive the path only from the archive's contents.
    // Each site's `firebase.json` serves these files as immutable,
    // and a lazy embed on an older page must
    // never load a different example after a new build.
    final path = 'assets/dartpad/${assetContentHash(bytes)}.tar.gz';
    final output = File(p.join(directory, path));
    if (!output.existsSync()) {
      output.parent.createSync(recursive: true);
      output.writeAsBytesSync(bytes);
    }
    return '/$path';
  }

  /// Parses the fence's YAML dependency map and reports errors at [_pagePath].
  YamlMap _parseDependencies(String? dependencies) {
    final block = 'A DartPad code block in $_pagePath';
    if (dependencies == null) {
      throw StateError(
        '$block is missing the dependencies option. '
        'Use dependencies="{}" for a Dart program without packages.',
      );
    }

    final parsed = loadYaml(dependencies, sourceUrl: p.toUri(_pagePath));
    if (parsed is! YamlMap) {
      throw StateError(
        '$block needs a YAML map for its dependencies, '
        'such as dependencies="{flutter: {sdk: flutter}}".',
      );
    }

    // YAML reads a descriptor written as `name:^1.2.3` as part of the name.
    for (final name in parsed.keys) {
      if (name is! String || !_packageNamePattern.hasMatch(name)) {
        throw StateError(
          '$block has an invalid package name "$name". '
          'Separate each name from its descriptor with a colon and a space.',
        );
      }
    }

    if (parsed case {'flutter': final flutter}) {
      if (flutter is! YamlMap || flutter['sdk'] != 'flutter') {
        throw StateError(
          '$block must declare the Flutter SDK as "flutter: {sdk: flutter}".',
        );
      }
    }

    return parsed;
  }
}
