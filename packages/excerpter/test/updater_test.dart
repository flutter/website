// Copyright (c) 2023. All rights reserved. Use of this source code
// is governed by a MIT-style license that can be found in the LICENSE file.

import 'dart:io';

import 'package:excerpter/excerpter.dart';
import 'package:io/io.dart';
import 'package:path/path.dart' as path;
import 'package:test/test.dart';

void main() {
  group('Updater setup', _setup);
  group('Default update behavior', _defaultBehavior);
  group('Excluded paths', _excludedPaths);
}

void _setup() {
  test('includes default exclusions', () {
    expect(
      Updater(baseSourcePath: 'example', validTargetExtensions: {'.md'})
          .excludePaths
          .any((excludePattern) => excludePattern.hasMatch('.dart_tool')),
      isTrue,
    );
  });
}

void _defaultBehavior() {
  final examplePath = path.join('test_data', 'example');
  final expectedPath = path.join('test_data', 'expected');
  final srcPath = path.join('test_data', 'src');
  final srcCopyPath = path.join('test_data', 'src_copy');

  final updater = Updater(
    baseSourcePath: examplePath,
    validTargetExtensions: {'.md'},
  );

  test('no updates - no errors - no update', () async {
    final results = await updater.update(expectedPath, makeUpdates: false);
    expect(results.warnings, hasLength(0));
    expect(results.errors, hasLength(0));
    expect(results.excerptsNeedingUpdates, equals(0));
    expect(results.excerptsVisited, greaterThan(0));
    expect(results.totalFilesToVisit, equals(4));
    expect(results.filesVisited, equals(4));
    expect(results.madeUpdates, isFalse);
  });

  test('update works', () async {
    copyPathSync(srcPath, srcCopyPath);

    final results = await updater.update(srcCopyPath, makeUpdates: true);
    expect(results.warnings, hasLength(0));
    expect(results.errors, hasLength(0));
    expect(results.excerptsNeedingUpdates, greaterThan(0));
    expect(results.excerptsNeedingUpdates, equals(results.excerptsVisited));
    expect(results.madeUpdates, isTrue);

    for (final expectedFile in Directory(expectedPath).listSync()) {
      if (expectedFile is File) {
        final updatedPath = path.join(
          srcCopyPath,
          path.basename(expectedFile.path),
        );
        final updatedFile = File(updatedPath);
        expect(updatedFile.existsSync(), isTrue);

        expect(
          expectedFile.readAsStringSync(),
          equals(updatedFile.readAsStringSync()),
        );
      }
    }

    Directory(srcCopyPath).deleteSync(recursive: true);
  });
}

void _excludedPaths() {
  late Directory temporaryDirectory;

  setUp(() {
    temporaryDirectory = Directory.systemTemp.createTempSync(
      'excerpter-updater-test-',
    );
    addTearDown(() => temporaryDirectory.deleteSync(recursive: true));
  });

  /// Creates a stale Markdown file at each of the [relativePaths] in
  /// [contentPath], then returns how many of them the updater visits.
  Future<int> countVisited(
    String contentPath,
    List<String> relativePaths, {
    Iterable<RegExp> excludePaths = const [],
  }) async {
    File(path.join(temporaryDirectory.path, 'source.dart'))
        .writeAsStringSync('void main() {}\n');
    for (final relativePath in relativePaths) {
      File(path.join(contentPath, relativePath))
        ..createSync(recursive: true)
        ..writeAsStringSync(
          '<?code-excerpt "source.dart"?>\n'
          '```dart\n'
          'outdated\n'
          '```\n',
        );
    }

    final results = await Updater(
      baseSourcePath: temporaryDirectory.path,
      validTargetExtensions: {'.md'},
      excludePaths: excludePaths,
    ).update(contentPath, makeUpdates: false);

    expect(results.errors, isEmpty);
    expect(results.excerptsNeedingUpdates, equals(results.filesVisited));
    return results.filesVisited;
  }

  test('hidden parent directories do not exclude the content', () async {
    final contentPath = path.join(
      temporaryDirectory.path,
      '.worktrees',
      'website',
      'content',
    );

    expect(
      await countVisited(contentPath, ['a.md', path.join('nested', 'b.md')]),
      equals(2),
    );
  });

  test('parent directory segments do not exclude the content', () async {
    final contentPath = path.join(
      temporaryDirectory.path,
      'examples',
      '..',
      'content',
    );
    Directory(path.join(temporaryDirectory.path, 'examples')).createSync();

    expect(await countVisited(contentPath, ['a.md']), equals(1));
  });

  test('hidden files and directories in the content are excluded', () async {
    final contentPath = path.join(
      temporaryDirectory.path,
      '.worktrees',
      'content',
    );

    expect(
      await countVisited(contentPath, [
        'a.md',
        '.hidden.md',
        path.join('.hidden', 'b.md'),
        path.join('nested', '.hidden', 'c.md'),
      ]),
      equals(1),
    );
  });

  test('custom exclusions match relative to the content', () async {
    final contentPath = path.join(temporaryDirectory.path, 'drafts', 'content');

    expect(
      await countVisited(
        contentPath,
        ['a.md', path.join('drafts', 'b.md')],
        excludePaths: [RegExp('drafts')],
      ),
      equals(1),
    );
  });
}
