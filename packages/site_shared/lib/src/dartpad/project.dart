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

/// Builds a standalone project for each DartPad code block on a page.
final class DartPadProjects {
  DartPadProjects(this._page);

  final Page _page;
  int _archiveCount = 0;

  static final RegExp _packageNamePattern = RegExp(r'^[a-z_][a-z0-9_]*$');

  /// Packages [source] with the [dependencies] declared on the code block.
  ///
  /// The [dependencies] option is a flow-style YAML map of
  /// package names to pub package descriptors.
  ({String archive, String? file}) build(
    String source, {
    required String? dependencies,
  }) {
    final packages = _parseDependencies(dependencies);
    final isFlutter = packages.containsKey('flutter');
    final file = isFlutter ? 'lib/main.dart' : 'bin/main.dart';
    final files = {file: source};
    if (packages.containsKey('video_player')) {
      files[file] = _registerVideoPlayer(source);
      files['lib/dartpad_plugins.dart'] = _videoPlugin;
      packages['flutter_web_plugins'] = {'sdk': 'flutter'};
      packages.putIfAbsent('video_player_web', () => '^2.4.0');
    }

    files['pubspec.yaml'] = YamlWriter(allowUnquotedStrings: true).write({
      'name': 'dartpad_example',
      // Keep the SDK constraint in sync with examples/pubspec.yaml.
      'environment': {'sdk': '^3.14.0'},
      if (packages.isNotEmpty) 'dependencies': packages,
      if (isFlutter) 'flutter': {'uses-material-design': true},
    });

    // DartPad opens `lib/main.dart` by default.
    return (archive: _archiveUrl(files), file: isFlutter ? null : file);
  }

  String _archiveUrl(Map<String, String> files) {
    final tar = Archive();
    for (final MapEntry(:key, :value) in files.entries) {
      tar.add(ArchiveFile.string(key, value)..lastModTime = 0);
    }
    final bytes = GZipCodec(level: 9).encode(TarEncoder().encodeBytes(tar));
    if (!kGenerateMode) {
      return Uri.dataFromBytes(bytes, mimeType: 'application/gzip').toString();
    }

    // Keep archive URLs stable across deploys for cached pages.
    final route = _page.url.replaceAll(RegExp(r'^/+|/+$'), '');
    final index = _archiveCount++;
    final path =
        'assets/dartpad/${route.isEmpty ? 'index' : route}/$index.tar.gz';
    final output = File(p.join('build', 'jaspr', path));
    output.parent.createSync(recursive: true);
    output.writeAsBytesSync(bytes);
    return '/$path';
  }

  Map<String, Object?> _parseDependencies(String? dependencies) {
    if (dependencies == null) {
      throw StateError(
        'A dartpad code block in ${_page.path} is missing the dependencies '
        'option. Use dependencies="{}" for a Dart program without packages.',
      );
    }
    final parsed = loadYaml(dependencies, sourceUrl: p.toUri(_page.path));
    if (parsed is! YamlMap) {
      throw StateError(
        'The dependencies option of a dartpad code block in ${_page.path} '
        'must be a flow-style YAML map, such as "{flutter: {sdk: flutter}}".',
      );
    }
    // YAML reads a descriptor written as `name:^1.2.3` as part of the name.
    for (final name in parsed.keys) {
      if (name is! String || !_packageNamePattern.hasMatch(name)) {
        throw StateError(
          'The dependencies option of a dartpad code block in ${_page.path} '
          'has an invalid package name "$name". '
          'Separate each name from its descriptor with a colon and a space.',
        );
      }
    }
    return Map<String, Object?>.from(parsed);
  }
}

// DartPad runs the open file and skips Flutter's generated plugin registrant.
// Register the web plugin in the archived copy of main().
String _registerVideoPlayer(String source) {
  final lastImport = RegExp(
    r'^import .*;$',
    multiLine: true,
  ).allMatches(source).lastOrNull;
  final main = RegExp(
    r'^void main\(\) (?:=> (.*);|\{)$',
    multiLine: true,
  ).firstMatch(source);
  if (lastImport == null || main == null) {
    throw StateError(
      'A video_player DartPad example needs an import and '
      'a one-line or block-bodied `void main()`.',
    );
  }
  const registration = 'dartpad.registerVideoPlayer();';
  final registered = switch (main[1]) {
    final call? => 'void main() {\n  $registration\n  $call;\n}',
    null => 'void main() {\n  $registration',
  };
  // Edit main before the earlier imports so the import offset stays valid.
  return source
      .replaceRange(main.start, main.end, registered)
      .replaceRange(
        lastImport.end,
        lastImport.end,
        "\n\nimport 'dartpad_plugins.dart' as dartpad;",
      );
}

const String _videoPlugin = '''
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:video_player_web/video_player_web.dart';

void registerVideoPlayer() {
  VideoPlayerPlugin.registerWith(webPluginRegistrar);
  webPluginRegistrar.registerMessageHandler();
}
''';
