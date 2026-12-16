// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/dartpad/dartpad_injector.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/page_extensions.dart';
import 'package:site_shared/src/dartpad/project.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// Renders the single DartPad block in [markdown].
Future<DartPadInjector> _embed(String markdown) async {
  final page = Page(
    path: 'test.md',
    url: '/test',
    content: markdown,
    config: const PageConfig(),
    loader: MemoryLoader(pages: const []),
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

/// Decodes the project files in [embed]'s development data URL.
Map<String, String> _files(DartPadInjector embed) {
  final bytes = Uri.parse(embed.archive).data!.contentAsBytes();
  final archive = TarDecoder().decodeBytes(gzip.decode(bytes));
  return {for (final file in archive) file.name: utf8.decode(file.content)};
}

/// Tests DartPad project generation and Markdown integration.
void main() {
  test('static archive URLs depend only on the project contents', () {
    final output = Directory.systemTemp.createTempSync('dartpad-');
    addTearDown(() => output.deleteSync(recursive: true));
    final page = DartPadProjects('one.md', outputDirectory: output.path);
    final other = DartPadProjects('two.md', outputDirectory: output.path);
    const source = 'void main() {}';
    const changed = 'void main() => print(1);';

    final first = page.build(source, dependencies: '{}').archive;
    final second = page.build(changed, dependencies: '{}').archive;
    expect(second, isNot(first));
    expect(other.build(changed, dependencies: '{}').archive, second);
    expect(other.build(source, dependencies: '{}').archive, first);

    final withPackage = page.build(source, dependencies: '{collection: any}');
    expect(withPackage.archive, isNot(first));

    final archives = Directory.fromUri(output.uri.resolve('assets/dartpad/'));
    expect(archives.listSync(), hasLength(3));
    for (final url in [first, second, withPackage.archive]) {
      final file = File.fromUri(output.uri.resolve('.$url'));
      final digest = sha256.convert(file.readAsBytesSync());
      final hash = base64Url.encode(digest.bytes).substring(0, 12);
      expect(url, '/assets/dartpad/$hash.tar.gz');
    }
  });

  test('builds a Flutter project from inline dependencies', () async {
    final embed = await _embed('''
```dartpad height="640" dependencies="{flutter: {sdk: flutter}, material_ui: ^1.11.0}"
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp());
```
''');
    final files = _files(embed);
    final pubspec = loadYaml(files['pubspec.yaml']!) as YamlMap;
    expect(embed.file, isNull);
    expect(embed.title, 'Example');
    expect(embed.height, 640);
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
    expect(embed.height, 400);
    expect(files[embed.file], 'void main() => print(1 < 2);\n');
    expect(pubspec['dependencies'], {'collection': '^1.19.0'});
    expect(pubspec, isNot(contains('flutter')));
  });

  test(
    'accepts an empty map without inheriting excerpt dependencies',
    () async {
      final embed = await _embed('''
<?code-excerpt "ui/widgets_intro/lib/main.dart"?>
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
      '<?code-excerpt "ui/widgets_intro/lib/main.dart"?>\n```dartpad',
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
      '```dartpad dependencies="{flutter: any}"',
      '```dartpad dependencies="{flutter: {sdk:flutter}}"',
    ]) {
      await expectLater(
        _embed('$opening\nvoid main() {}\n```'),
        throwsStateError,
        reason: opening,
      );
    }
  });
}
