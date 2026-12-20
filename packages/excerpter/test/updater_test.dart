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

  test('skips hidden entries but allows a hidden ancestor', () async {
    final temp = Directory.systemTemp.createTempSync('excerpter-');
    addTearDown(() => temp.deleteSync(recursive: true));

    final docs = path.join(temp.path, '.worktrees', 'website', 'docs');
    Directory(path.join(docs, '.cache')).createSync(recursive: true);
    File(path.join(srcPath, 'simple.md')).copySync(path.join(docs, 'page.md'));
    final current = File(path.join(expectedPath, 'simple.md'));
    current.copySync(path.join(docs, '.draft.md'));
    current.copySync(path.join(docs, '.cache', 'page.md'));

    final results = await updater.update(docs, makeUpdates: false);
    expect(results.errors, isEmpty);
    expect(results.filesVisited, 1);
    expect(results.excerptsNeedingUpdates, greaterThan(0));

    final hidden = await updater.update(
      path.join(docs, '.cache', '.'),
      makeUpdates: false,
    );
    expect(hidden.filesVisited, 0);
  });

  test('treats backslashes as filename characters on POSIX', () async {
    final temp = Directory.systemTemp.createTempSync('excerpter-');
    addTearDown(() => temp.deleteSync(recursive: true));
    final source = File(path.join(srcPath, 'simple.md'));
    final hidden = source.copySync(path.join(temp.path, r'.draft\notes.md'));
    final visible = source.copySync(path.join(temp.path, r'report\.draft.md'));

    final result = await updater.update(temp.path);
    expect(result.errors, isEmpty);
    expect(result.filesVisited, 1);
    expect(hidden.readAsStringSync(), source.readAsStringSync());
    expect(visible.readAsStringSync(), isNot(source.readAsStringSync()));
  }, skip: Platform.isWindows);

  test('custom exclusions still match the full path', () async {
    final temp = Directory.systemTemp.createTempSync('excerpter-');
    addTearDown(() => temp.deleteSync(recursive: true));
    final skipped = path.join(temp.path, 'skip.md');
    File(path.join(expectedPath, 'simple.md')).copySync(skipped);
    File(path.join(srcPath, 'simple.md'))
        .copySync(path.join(temp.path, '.draft.md'));

    final custom = Updater(
      baseSourcePath: examplePath,
      validTargetExtensions: {'.md'},
      withDefaultExclusions: false,
      excludePaths: [RegExp(RegExp.escape(skipped))],
    );
    final results = await custom.update(temp.path, makeUpdates: false);
    expect(results.errors, isEmpty);
    expect(results.filesVisited, 1);
    expect(results.excerptsNeedingUpdates, greaterThan(0));
  });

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
