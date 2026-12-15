// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/dartpad/dartpad_injector.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/page_extensions.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

Future<DartPadInjector> _embed(String markdown) async {
  final page = Page(
    path: 'test.md',
    url: '/test',
    content: markdown,
    config: const PageConfig(),
    loader: FilesystemLoader('.'),
  );
  final nodes = const DashMarkdownParser().parsePage(page);
  const processor = CodeBlockProcessor(defaultTitle: 'Example');
  final processed = await processor.apply(page, nodes);
  return processed
      .whereType<ComponentNode>()
      .map((node) => node.component)
      .whereType<DartPadInjector>()
      .single;
}

Map<String, String> _files(DartPadInjector embed) {
  final bytes = Uri.parse(embed.archive).data!.contentAsBytes();
  final archive = TarDecoder().decodeBytes(gzip.decode(bytes));
  return {for (final file in archive) file.name: utf8.decode(file.content)};
}

void main() {
  test(
    'registers the video plugin before runApp when video_player is declared',
    () async {
      final embed = await _embed('''
<?code-excerpt path-base="cookbook/plugins/play_video"?>
<?code-excerpt "lib/main.dart"?>
```dartpad height="640" dependencies="{flutter: {sdk: flutter}, material_ui: ^1.11.0, video_player: ^2.14.1}"
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp());
```
''');
      final files = _files(embed);
      final pubspec = loadYaml(files['pubspec.yaml']!) as YamlMap;
      expect(embed.file, isNull);
      expect(embed.height, 640);
      expect(pubspec['dependencies'], {
        'flutter': {'sdk': 'flutter'},
        'material_ui': '^1.11.0',
        'video_player': '^2.14.1',
        'flutter_web_plugins': {'sdk': 'flutter'},
        'video_player_web': '^2.4.0',
      });
      expect(files['lib/dartpad_plugins.dart'], contains('VideoPlayerPlugin'));
      expect(
        files['lib/main.dart'],
        stringContainsInOrder([
          "import 'dartpad_plugins.dart' as dartpad;",
          'dartpad.registerVideoPlayer();',
          'runApp(const MaterialApp());',
        ]),
      );
    },
  );

  test('builds a Flutter project from inline dependencies', () async {
    final embed = await _embed('''
```dartpad dependencies="{flutter: {sdk: flutter}, material_ui: ^1.11.0}"
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp());
```
''');
    final files = _files(embed);
    final pubspec = loadYaml(files['pubspec.yaml']!) as YamlMap;
    expect(embed.height, 400);
    expect(files.keys, unorderedEquals(['lib/main.dart', 'pubspec.yaml']));
    expect(pubspec['dependencies'], {
      'flutter': {'sdk': 'flutter'},
      'material_ui': '^1.11.0',
    });
    expect(pubspec['flutter'], {'uses-material-design': true});
  });

  test('builds a Dart project with package dependencies', () async {
    final embed = await _embed('''
```dartpad dependencies="{collection: ^1.19.0}"
void main() => print(1 < 2);
```
''');
    final files = _files(embed);
    final pubspec = loadYaml(files['pubspec.yaml']!) as YamlMap;
    expect(embed.file, 'bin/main.dart');
    expect(files[embed.file], 'void main() => print(1 < 2);\n');
    expect(pubspec['dependencies'], {'collection': '^1.19.0'});
    expect(pubspec, isNot(contains('flutter')));
  });

  test(
    'accepts an empty map without inheriting excerpt dependencies',
    () async {
      final embed = await _embed('''
<?code-excerpt "cookbook/plugins/play_video/lib/main.dart"?>
```dartpad dependencies="{}"
void main() {}
```
''');
      final files = _files(embed);
      expect(embed.file, 'bin/main.dart');
      expect(files.keys, unorderedEquals(['bin/main.dart', 'pubspec.yaml']));
      expect(loadYaml(files['pubspec.yaml']!), {
        'name': 'dartpad_example',
        'environment': {'sdk': '^3.14.0'},
      });
    },
  );

  test('requires dependencies with or without an excerpt', () async {
    for (final opening in [
      '```dartpad',
      '<?code-excerpt "cookbook/plugins/play_video/lib/main.dart"?>\n```dartpad',
    ]) {
      await expectLater(
        _embed('$opening\nvoid main() {}\n```'),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('test.md is missing the dependencies option'),
          ),
        ),
        reason: opening,
      );
    }
  });

  test('rejects invalid dependencies', () async {
    for (final opening in [
      '```dartpad dependencies=""',
      '```dartpad dependencies="[]"',
      '```dartpad dependencies="{collection:^1.19.0}"',
    ]) {
      await expectLater(
        _embed('$opening\nvoid main() {}\n```'),
        throwsStateError,
        reason: opening,
      );
    }
  });
}
