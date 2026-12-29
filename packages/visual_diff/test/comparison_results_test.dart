// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as path;
import 'package:test/test.dart';
import 'package:visual_diff/visual_diff.dart';

void main() {
  group('discardComparisonResults', () {
    late Directory directory;

    File file(String name) => File(path.join(directory.path, name));

    void writeScreenshots(String folder, int red) {
      final image = img.Image(width: 10, height: 10)
        ..clear(img.ColorRgb8(red, 0, 0));
      for (final name in ['a@desktop', 'a@mobile', 'b@desktop']) {
        file('$folder/$name.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(img.encodePng(image));
      }
    }

    setUp(() async {
      directory = Directory.systemTemp.createTempSync('comparison_results_');
      addTearDown(() => directory.deleteSync(recursive: true));
      writeScreenshots('baseline', 0);
      writeScreenshots('current', 255);
      final manifest = await const BatchDiffer().run(
        baselineDir: Directory(path.join(directory.path, 'baseline')),
        currentDir: Directory(path.join(directory.path, 'current')),
        diffOutputDir: Directory(path.join(directory.path, 'diff')),
        manifestFile: file('diff_manifest.json'),
        site: 'docs',
        baseRef: 'baseline',
        onProgress: (_) {},
      );
      expect(manifest.changedCount, 3);
    });

    test('removes all results but keeps the baseline', () {
      discardComparisonResults(directory);
      expect(
        directory.listSync().map((entity) => path.basename(entity.path)),
        ['baseline'],
      );
    });

    test('removes results only for the specified screenshots', () {
      discardComparisonResults(directory, filenames: {'a@desktop.png'});

      final manifest = DiffManifest.loadFromFile(file('diff_manifest.json'));
      expect(manifest.changedCount, 2);
      expect(
        manifest.entries.map((entry) => entry.filename),
        unorderedEquals(['a@mobile.png', 'b@desktop.png']),
      );
      for (final folder in ['current', 'diff']) {
        expect(file('$folder/a@desktop.png').existsSync(), isFalse);
        expect(file('$folder/a@mobile.png').existsSync(), isTrue);
        expect(file('$folder/b@desktop.png').existsSync(), isTrue);
      }
      expect(file('baseline/a@desktop.png').existsSync(), isTrue);
    });

    test('updates metadata for other viewports of the same route', () {
      void writeMetadata(String folder, String title) =>
          file('$folder/metadata.json').writeAsStringSync(
            jsonEncode({'/a': HeaderMetadata(title: title)}),
          );

      final manifestFile = file('diff_manifest.json');
      List<bool> metadataChanges() => [
        for (final entry in DiffManifest.loadFromFile(manifestFile).entries)
          if (entry.route == '/a') entry.hasHeaderDiff,
      ];

      writeMetadata('baseline', 'Old');
      writeMetadata('current', 'New');
      discardComparisonResults(directory, filenames: {'a@desktop.png'});
      expect(metadataChanges(), [true]);

      writeMetadata('baseline', 'New');
      discardComparisonResults(directory, filenames: {'a@desktop.png'});
      expect(metadataChanges(), [false]);
    });

    test('keeps metadata for viewports that were not captured', () async {
      file('diff_manifest.json').deleteSync();
      for (final name in ['a@desktop', 'a@mobile']) {
        file('current/$name.png').deleteSync();
      }
      file('baseline/metadata.json').writeAsStringSync(
        jsonEncode({'/a': const HeaderMetadata(title: 'A')}),
      );
      await const BatchDiffer().run(
        baselineDir: Directory(path.join(directory.path, 'baseline')),
        currentDir: Directory(path.join(directory.path, 'current')),
        diffOutputDir: Directory(path.join(directory.path, 'diff')),
        manifestFile: file('diff_manifest.json'),
        site: 'docs',
        baseRef: 'baseline',
        targetRoutes: {'/b'},
        onProgress: (_) {},
      );

      discardComparisonResults(directory, filenames: {'a@desktop.png'});

      final entry = DiffManifest.loadFromFile(
        file('diff_manifest.json'),
      ).entries.singleWhere((entry) => entry.route == '/a');
      expect(entry.viewport, 'mobile');
      expect(entry.hasHeaderDiff, isFalse);
    });

    test('allows results that do not exist', () {
      discardComparisonResults(directory);
      discardComparisonResults(directory);
      discardComparisonResults(directory, filenames: {'a@desktop.png'});
      expect(file('diff_manifest.json').existsSync(), isFalse);
    });
  });
}
