// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:jaspr/server.dart' show kGenerateMode;
import 'package:jaspr_content/jaspr_content.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';
import 'package:yaml_writer/yaml_writer.dart';

import '../utils/cache_busted_build_asset_url.dart';

/// Builds standalone projects for the DartPad code blocks on one page.
///
/// Share one instance across the page so nested blocks get distinct URLs.
final class DartPadProjects {
  /// Creates a builder for a single page, starting its archive index at zero.
  DartPadProjects(this._page);

  /// The page whose URL determines the archive directory.
  final Page _page;

  /// The index of the next archive written during static generation.
  int _archiveCount = 0;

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
    if (!kGenerateMode) {
      return Uri.dataFromBytes(bytes, mimeType: 'application/gzip').toString();
    }

    // Keep the path stable for cached pages. The hash lets a newly deployed
    // page request the latest archive even when the old one is cached.
    final route = _page.url.replaceAll(RegExp(r'^/+|/+$'), '');
    final index = _archiveCount++;
    final path =
        'assets/dartpad/${route.isEmpty ? 'index' : route}/$index.tar.gz';
    final output = File(p.join('build', 'jaspr', path));
    output.parent.createSync(recursive: true);
    output.writeAsBytesSync(bytes);
    return cacheBustedBuildAssetUrl('/$path');
  }

  /// Parses the fence's YAML dependency map and reports errors on [_page].
  YamlMap _parseDependencies(String? dependencies) {
    final block = 'A DartPad code block in ${_page.path}';
    if (dependencies == null) {
      throw StateError(
        '$block is missing the dependencies option. '
        'Use dependencies="{}" for a Dart program without packages.',
      );
    }
    final parsed = loadYaml(dependencies, sourceUrl: p.toUri(_page.path));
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
