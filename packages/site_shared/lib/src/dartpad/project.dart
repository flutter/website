// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';
import 'dart:isolate';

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
  String _pathBase = '';
  String? _nextExcerpt;
  int _archiveCount = 0;

  static final RegExp _pathBasePattern = RegExp(
    r'^<!--code-excerpt\s+path-base\s*=\s*"([^"]*)"',
  );
  static final RegExp _excerptPattern = RegExp(
    r'^<!--code-excerpt\s+"([^"\s]+)',
  );
  static final RegExp _packageNamePattern = RegExp(r'^[a-z_][a-z0-9_]*$');

  // Both sites share the repository's .dart_tool/package_config.json.
  static final String _examplesDirectory = p.canonicalize(
    p.fromUri(Isolate.packageConfigSync!.resolve('../examples')),
  );

  /// Tracks the page's excerpt directory and consumes a file directive at
  /// the next block, even when that block is an ordinary code sample.
  String? excerptFor(Node node) {
    if (node case TextNode(:final text, :final raw)) {
      if (text.trim().isEmpty) return null;
      if (raw && text.startsWith('<!--code-excerpt')) {
        if (_pathBasePattern.firstMatch(text) case final match?) {
          _pathBase = match[1]!;
        }
        final file = _excerptPattern.firstMatch(text)?[1];
        _nextExcerpt = file == null ? null : p.join(_pathBase, file);
        return null;
      }
    }
    final excerpt = _nextExcerpt;
    _nextExcerpt = null;
    return excerpt;
  }

  /// Packages [source] with the pubspec of the example at [excerpt] or,
  /// without an excerpt, with the [dependencies] code block option.
  ///
  /// The [dependencies] option is a flow-style YAML map of
  /// package names to pub package descriptors.
  ({String archive, String? file}) build(
    String source, {
    required String? excerpt,
    required String? dependencies,
  }) {
    final pubspec = _pubspec(excerpt, dependencies);
    final packages = Map<String, Object?>.from(
      pubspec['dependencies'] as YamlMap? ?? const {},
    );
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
      'name': pubspec['name'],
      'environment': pubspec['environment'],
      if (packages.isNotEmpty) 'dependencies': packages,
      if (pubspec['flutter'] case final settings?)
        'flutter': settings
      else if (isFlutter)
        'flutter': {'uses-material-design': true},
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

  Map<Object?, Object?> _pubspec(String? excerpt, String? dependencies) =>
      switch ((excerpt, dependencies)) {
        (final excerpt?, null) => _examplePubspec(excerpt),
        (null, final dependencies?) => {
          'name': 'dartpad_example',
          'environment': _readPubspec(_examplesDirectory)['environment'],
          'dependencies': _parseDependencies(dependencies),
        },
        (null, null) => throw StateError(
          'A dartpad code block in ${_page.path} needs a preceding '
          'code-excerpt directive or a dependencies option.',
        ),
        (_?, _?) => throw StateError(
          'A dartpad code block in ${_page.path} has both a code-excerpt '
          'directive and a dependencies option. '
          "Remove the option and edit the example's pubspec instead.",
        ),
      };

  YamlMap _examplePubspec(String excerpt) {
    final file = p.canonicalize(p.join(_examplesDirectory, excerpt));
    var directory = p.dirname(file);
    while (p.isWithin(_examplesDirectory, directory)) {
      if (File(p.join(directory, 'pubspec.yaml')).existsSync()) {
        return _readPubspec(directory);
      }
      directory = p.dirname(directory);
    }
    throw StateError('No example pubspec for "$excerpt" in ${_page.path}.');
  }

  YamlMap _readPubspec(String directory) {
    final path = p.join(directory, 'pubspec.yaml');
    return loadYaml(_page.readPartialSync(path), sourceUrl: p.toUri(path))
        as YamlMap;
  }

  YamlMap _parseDependencies(String dependencies) {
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
    return parsed;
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
