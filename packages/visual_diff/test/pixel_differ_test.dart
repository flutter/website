// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:test/test.dart';
import 'package:visual_diff/visual_diff.dart';

void main() {
  group('PixelDiffer', () {
    test('reports no changes for identical images', () {
      final img1 = img.Image(width: 50, height: 50);
      final img2 = img.Image(width: 50, height: 50);

      for (var y = 0; y < 50; y++) {
        for (var x = 0; x < 50; x++) {
          img1.setPixelRgba(x, y, 200, 200, 200, 255);
          img2.setPixelRgba(x, y, 200, 200, 200, 255);
        }
      }

      const differ = PixelDiffer();
      final result = differ.compare(img1, img2);

      expect(result.hasDiff, isFalse);
      expect(result.diffPixels, equals(0));
      expect(result.diffPercentage, equals(0.0));
      expect(result.diffImage, isNull);
    });

    test('finds changed pixels', () {
      final img1 = img.Image(width: 100, height: 100);
      final img2 = img.Image(width: 100, height: 100);

      img.fill(img1, color: img.ColorRgba8(255, 255, 255, 255));
      img.fill(img2, color: img.ColorRgba8(255, 255, 255, 255));

      for (var y = 30; y < 40; y++) {
        for (var x = 20; x < 30; x++) {
          img2.setPixelRgba(x, y, 0, 0, 0, 255);
        }
      }

      const differ = PixelDiffer();
      final result = differ.compare(img1, img2);

      expect(result.hasDiff, isTrue);
      expect(result.diffPixels, equals(100));
      expect(result.totalPixels, equals(10000));
      expect(result.diffPercentage, equals(1.0));
      expect(result.diffImage, isNotNull);
    });

    test('counts extra pixels when the image height changes', () {
      final img1 = img.Image(width: 50, height: 50);
      final img2 = img.Image(width: 50, height: 60);

      img.fill(img1, color: img.ColorRgba8(255, 255, 255, 255));
      img.fill(img2, color: img.ColorRgba8(255, 255, 255, 255));

      const differ = PixelDiffer();
      final result = differ.compare(img1, img2);

      expect(result.hasDiff, isTrue);
      expect(result.diffPixels, equals(50 * 10));
      expect(result.totalPixels, equals(50 * 60));
    });

    test('treats differences of fewer than 50 pixels as equal by default', () {
      final img1 = img.Image(width: 50, height: 50);
      final img2 = img.Image(width: 50, height: 50);

      img.fill(img1, color: img.ColorRgba8(255, 255, 255, 255));
      img.fill(img2, color: img.ColorRgba8(255, 255, 255, 255));

      // A 25-pixel change falls below the threshold.
      for (var x = 0; x < 25; x++) {
        img2.setPixelRgba(x, 0, 0, 0, 0, 255);
      }

      const differ = PixelDiffer();
      final result = differ.compare(img1, img2);

      expect(result.hasDiff, isFalse);
      expect(result.diffPixels, equals(0));
      expect(result.diffPercentage, equals(0.0));
      expect(result.diffImage, isNull);
    });

    test('flags differences of at least 50 pixels as changed by default', () {
      final img1 = img.Image(width: 50, height: 50);
      final img2 = img.Image(width: 50, height: 50);

      img.fill(img1, color: img.ColorRgba8(255, 255, 255, 255));
      img.fill(img2, color: img.ColorRgba8(255, 255, 255, 255));

      // A 50-pixel change meets the threshold exactly.
      for (var x = 0; x < 50; x++) {
        img2.setPixelRgba(x, 0, 0, 0, 0, 255);
      }

      const differ = PixelDiffer();
      final result = differ.compare(img1, img2);

      expect(result.hasDiff, isTrue);
      expect(result.diffPixels, equals(50));
      expect(result.diffImage, isNotNull);
    });
  });

  group('parseSnapshotName', () {
    test('parses root desktop snapshot', () {
      final parsed = parseSnapshotName('__root__@desktop.png');
      expect(parsed.route, equals('/'));
      expect(parsed.viewport, equals('desktop'));
    });

    test('parses nested mobile snapshot', () {
      final parsed = parseSnapshotName('reference__flutter-cli@mobile.png');
      expect(parsed.route, equals('/reference/flutter-cli'));
      expect(parsed.viewport, equals('mobile'));
    });
  });

  group('BatchDiffer', () {
    test('classifies each screenshot by status', () async {
      final tempDir = Directory.systemTemp.createTempSync('batch_diff_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final baselineDir = Directory('${tempDir.path}/baseline')..createSync();
      final currentDir = Directory('${tempDir.path}/current')..createSync();
      final diffDir = Directory('${tempDir.path}/diff');
      final manifestFile = File('${tempDir.path}/manifest.json');

      final redImg = img.Image(width: 20, height: 20);
      img.fill(redImg, color: img.ColorRgba8(255, 0, 0, 255));
      final blueImg = img.Image(width: 20, height: 20);
      img.fill(blueImg, color: img.ColorRgba8(0, 0, 255, 255));

      File('${baselineDir.path}/unchanged@desktop.png')
          .writeAsBytesSync(img.encodePng(redImg));
      File('${currentDir.path}/unchanged@desktop.png')
          .writeAsBytesSync(img.encodePng(redImg));

      File('${baselineDir.path}/changed@desktop.png')
          .writeAsBytesSync(img.encodePng(redImg));
      File('${currentDir.path}/changed@desktop.png')
          .writeAsBytesSync(img.encodePng(blueImg));

      File('${baselineDir.path}/removed@desktop.png')
          .writeAsBytesSync(img.encodePng(redImg));

      File('${currentDir.path}/added@desktop.png')
          .writeAsBytesSync(img.encodePng(blueImg));

      const batch = BatchDiffer();
      final progress = <String>[];
      final manifest = await batch.run(
        baselineDir: baselineDir,
        currentDir: currentDir,
        diffOutputDir: diffDir,
        manifestFile: manifestFile,
        site: 'docs',
        baseRef: 'main',
        onProgress: progress.add,
      );

      expect(progress, contains('Comparing 4 screenshots...'));
      expect(manifest.totalCount, equals(4));
      expect(manifest.changedCount, equals(1));
      expect(manifest.addedCount, equals(1));
      expect(manifest.removedCount, equals(1));
      expect(manifest.unchangedCount, equals(1));

      expect(manifestFile.existsSync(), isTrue);
      expect(File('${diffDir.path}/changed@desktop.png').existsSync(), isTrue);
    });

    test(
      'updates only the selected routes in the saved report',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('batch_targeted_');
        addTearDown(() => tempDir.deleteSync(recursive: true));

        final baselineDir = Directory('${tempDir.path}/baseline')..createSync();
        final currentDir = Directory('${tempDir.path}/current')..createSync();
        final diffDir = Directory('${tempDir.path}/diff');
        final manifestFile = File('${tempDir.path}/manifest.json');

        final redImg = img.Image(width: 10, height: 10);
        img.fill(redImg, color: img.ColorRgba8(255, 0, 0, 255));
        final blueImg = img.Image(width: 10, height: 10);
        img.fill(blueImg, color: img.ColorRgba8(0, 0, 255, 255));

        // Only /ui/widgets differs from the baseline.
        File('${baselineDir.path}/ui__widgets@desktop.png')
            .writeAsBytesSync(img.encodePng(redImg));
        File('${currentDir.path}/ui__widgets@desktop.png')
            .writeAsBytesSync(img.encodePng(blueImg));

        File('${baselineDir.path}/cookbook@desktop.png')
            .writeAsBytesSync(img.encodePng(redImg));
        File('${currentDir.path}/cookbook@desktop.png')
            .writeAsBytesSync(img.encodePng(redImg));

        const batch = BatchDiffer();

        final initialManifest = await batch.run(
          baselineDir: baselineDir,
          currentDir: currentDir,
          diffOutputDir: diffDir,
          manifestFile: manifestFile,
          site: 'docs',
          baseRef: 'main',
          onProgress: (_) {},
        );

        expect(initialManifest.totalCount, equals(2));
        expect(initialManifest.changedCount, equals(1));
        expect(initialManifest.unchangedCount, equals(1));

        // Restore the baseline image for /ui/widgets.
        File('${currentDir.path}/ui__widgets@desktop.png')
            .writeAsBytesSync(img.encodePng(redImg));

        final progressLogs = <String>[];

        final targetedManifest = await batch.run(
          baselineDir: baselineDir,
          currentDir: currentDir,
          diffOutputDir: diffDir,
          manifestFile: manifestFile,
          site: 'docs',
          baseRef: 'main',
          targetRoutes: {'/ui/widgets'},
          onProgress: progressLogs.add,
        );

        expect(progressLogs, contains('Comparing 1 screenshot for 1 route...'));
        expect(
          progressLogs.any((l) => l.contains('cookbook')),
          isFalse,
        );

        // Keep both routes in the report after updating only one.
        expect(targetedManifest.totalCount, equals(2));
        expect(targetedManifest.changedCount, equals(0));
        expect(targetedManifest.unchangedCount, equals(2));

        expect(
          File('${diffDir.path}/ui__widgets@desktop.png').existsSync(),
          isFalse,
        );
      },
    );

    test(
      'reports metadata changes even when the screenshots match',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('batch_meta_test_');
        addTearDown(() => tempDir.deleteSync(recursive: true));

        final baselineDir = Directory('${tempDir.path}/baseline')..createSync();
        final currentDir = Directory('${tempDir.path}/current')..createSync();
        final diffDir = Directory('${tempDir.path}/diff');
        final manifestFile = File('${tempDir.path}/manifest.json');

        final redImg = img.Image(width: 10, height: 10);
        img.fill(redImg, color: img.ColorRgba8(255, 0, 0, 255));

        File('${baselineDir.path}/ui__widgets@desktop.png')
            .writeAsBytesSync(img.encodePng(redImg));
        File('${currentDir.path}/ui__widgets@desktop.png')
            .writeAsBytesSync(img.encodePng(redImg));

        const batch = BatchDiffer();
        final manifest = await batch.run(
          baselineDir: baselineDir,
          currentDir: currentDir,
          diffOutputDir: diffDir,
          manifestFile: manifestFile,
          site: 'docs',
          baseRef: 'main',
          baselineMetadata: {
            '/ui/widgets': const HeaderMetadata(
              title: 'Old Title',
              meta: {'description': 'Old Description'},
            ),
          },
          currentMetadata: {
            '/ui/widgets': const HeaderMetadata(
              title: 'New Title',
              meta: {'description': 'New Description'},
            ),
          },
          onProgress: (_) {},
        );

        expect(manifest.changedCount, equals(0));
        expect(manifest.unchangedCount, equals(1));
        expect(manifest.metadataChangedCount, equals(1));
        expect(manifest.hasDiff, isTrue);

        final entry = manifest.entries.first;
        expect(entry.hasHeaderDiff, isTrue);
        expect(entry.headerDiff?.titleChanged, isTrue);
        expect(entry.headerDiff?.baselineTitle, equals('Old Title'));
        expect(entry.headerDiff?.currentTitle, equals('New Title'));
        expect(
          entry.headerDiff?.metaChanges['description']?.type,
          equals(HeaderPropertyChangeType.modified),
        );
      },
    );

    test('reports a failed capture despite an earlier screenshot', () async {
      final tempDir = Directory.systemTemp.createTempSync('batch_failed_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final baselineDir = Directory('${tempDir.path}/baseline')..createSync();
      final currentDir = Directory('${tempDir.path}/current')..createSync();
      final png = img.encodePng(img.Image(width: 10, height: 10));
      File('${baselineDir.path}/page@desktop.png').writeAsBytesSync(png);
      File('${currentDir.path}/page@desktop.png').writeAsBytesSync(png);
      File(
        '${currentDir.path}/failed.json',
      ).writeAsStringSync('{"page@desktop.png": "Timed out"}');

      final manifest = await const BatchDiffer().run(
        baselineDir: baselineDir,
        currentDir: currentDir,
        diffOutputDir: Directory('${tempDir.path}/diff'),
        manifestFile: File('${tempDir.path}/manifest.json'),
        site: 'docs',
        baseRef: 'baseline',
        targetRoutes: {'/page'},
      );

      expect(manifest.entries.single.status, DiffStatus.failed);
      expect(manifest.entries.single.errorMessage, 'Timed out');
      expect(manifest.hasDiff, isTrue);
    });

    test('keeps results for other viewports of a selected route', () async {
      final tempDir = Directory.systemTemp.createTempSync('batch_viewport_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final png = img.encodePng(img.Image(width: 10, height: 10));
      final [baselineDir, currentDir] = [
        for (final name in ['baseline', 'current'])
          Directory('${tempDir.path}/$name')..createSync(),
      ];
      for (final directory in [baselineDir, currentDir]) {
        for (final viewport in ['desktop', 'mobile']) {
          File('${directory.path}/ui@$viewport.png').writeAsBytesSync(png);
        }
      }

      Future<DiffManifest> compare({
        Set<String>? routes,
        Set<String>? viewports,
      }) => const BatchDiffer().run(
        baselineDir: baselineDir,
        currentDir: currentDir,
        diffOutputDir: Directory('${tempDir.path}/diff'),
        manifestFile: File('${tempDir.path}/manifest.json'),
        site: 'docs',
        baseRef: 'baseline',
        targetRoutes: routes,
        targetViewports: viewports,
        onProgress: (_) {},
      );

      await compare();
      final manifest = await compare(routes: {'/ui'}, viewports: {'desktop'});
      expect(
        manifest.entries.map((entry) => entry.viewport),
        unorderedEquals(['desktop', 'mobile']),
      );
    });

    test('updates metadata for other viewports of a selected route', () async {
      final tempDir = Directory.systemTemp.createTempSync('batch_metadata_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final png = img.encodePng(img.Image(width: 10, height: 10));
      for (final directory in ['baseline', 'current']) {
        for (final viewport in ['desktop', 'mobile']) {
          File('${tempDir.path}/$directory/ui@$viewport.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png);
        }
      }

      Future<DiffManifest> compare(String title, {Set<String>? viewports}) =>
          const BatchDiffer().run(
            baselineDir: Directory('${tempDir.path}/baseline'),
            currentDir: Directory('${tempDir.path}/current'),
            diffOutputDir: Directory('${tempDir.path}/diff'),
            manifestFile: File('${tempDir.path}/manifest.json'),
            site: 'docs',
            baseRef: 'baseline',
            targetRoutes: {'/ui'},
            targetViewports: viewports,
            baselineMetadata: {'/ui': const HeaderMetadata(title: 'Original')},
            currentMetadata: {'/ui': HeaderMetadata(title: title)},
            onProgress: (_) {},
          );

      expect((await compare('Edited')).metadataChangedCount, 2);
      final manifest = await compare('Original', viewports: {'desktop'});
      expect(manifest.totalCount, 2);
      expect(manifest.hasDiff, isFalse);
    });

    test(
      'omits viewports of a selected route that were not captured',
      () async {
        final tempDir = Directory.systemTemp.createTempSync(
          'batch_uncaptured_',
        );
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final png = img.encodePng(img.Image(width: 10, height: 10));
        for (final name in [
          for (final page in ['ui', 'other'])
            for (final viewport in ['desktop', 'mobile'])
              'baseline/$page@$viewport',
          'current/ui@desktop',
          'current/other@desktop',
        ]) {
          File('${tempDir.path}/$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png);
        }

        // The first report lists `ui` as a page outside the comparison.
        for (final route in ['/other', '/ui']) {
          final manifest = await const BatchDiffer().run(
            baselineDir: Directory('${tempDir.path}/baseline'),
            currentDir: Directory('${tempDir.path}/current'),
            diffOutputDir: Directory('${tempDir.path}/diff'),
            manifestFile: File('${tempDir.path}/manifest.json'),
            site: 'docs',
            baseRef: 'baseline',
            targetRoutes: {route},
            targetViewports: {'desktop'},
            onProgress: (_) {},
          );
          expect(
            manifest.entries
                .where((entry) => entry.route == route)
                .map((entry) => entry.viewport),
            ['desktop'],
          );
        }
      },
    );

    test('compares only the specified screenshots', () async {
      final tempDir = Directory.systemTemp.createTempSync('batch_filenames_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      void write(String name, int red) => File('${tempDir.path}/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(
          img.encodePng(
            img.Image(width: 10, height: 10)..clear(img.ColorRgb8(red, 0, 0)),
          ),
        );
      Future<Map<String, DiffStatus>> compare([Set<String>? filenames]) async {
        final manifest = await const BatchDiffer().run(
          baselineDir: Directory('${tempDir.path}/baseline'),
          currentDir: Directory('${tempDir.path}/current'),
          diffOutputDir: Directory('${tempDir.path}/diff'),
          manifestFile: File('${tempDir.path}/manifest.json'),
          site: 'docs',
          baseRef: 'baseline',
          targetFilenames: filenames,
          onProgress: (_) {},
        );
        return {for (final entry in manifest.entries) entry.id: entry.status};
      }

      for (final name in ['ui@desktop', 'ui@mobile', 'old@desktop']) {
        write('baseline/$name', 0);
      }
      write('current/ui@desktop', 255);
      write('current/ui@mobile', 255);
      expect(await compare(), {
        'ui@desktop': DiffStatus.changed,
        'ui@mobile': DiffStatus.changed,
        'old@desktop': DiffStatus.removed,
      });

      // This page wasn't part of the last comparison.
      write('baseline/other@desktop', 0);
      write('baseline/ui@desktop', 255);
      const updated = {
        'ui@desktop': DiffStatus.unchanged,
        'ui@mobile': DiffStatus.changed,
        'old@desktop': DiffStatus.removed,
        'other@desktop': DiffStatus.unchanged,
      };
      expect(await compare({'ui@desktop.png'}), updated);
      expect(await compare({}), updated);
    });

    test('reports screenshots that it cannot decode as failed', () async {
      final tempDir = Directory.systemTemp.createTempSync('batch_corrupt_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      File('${tempDir.path}/baseline/ui@desktop.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(img.encodePng(img.Image(width: 10, height: 10)));
      File('${tempDir.path}/current/ui@desktop.png')
        ..createSync(recursive: true)
        ..writeAsStringSync('Not a PNG');

      final manifest = await const BatchDiffer().run(
        baselineDir: Directory('${tempDir.path}/baseline'),
        currentDir: Directory('${tempDir.path}/current'),
        diffOutputDir: Directory('${tempDir.path}/diff'),
        manifestFile: File('${tempDir.path}/manifest.json'),
        site: 'docs',
        baseRef: 'baseline',
        onProgress: (_) {},
      );
      expect(manifest.entries.single.status, DiffStatus.failed);
      expect(manifest.entries.single.errorMessage, contains('current'));
    });

    test('identifies a change to the canonical URL in the log', () async {
      final tempDir = Directory.systemTemp.createTempSync('batch_canonical_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final baseline = Directory('${tempDir.path}/baseline')..createSync();
      final current = Directory('${tempDir.path}/current')..createSync();
      final image = img.encodePng(img.Image(width: 10, height: 10));
      for (final directory in [baseline, current]) {
        File('${directory.path}/ui@desktop.png').writeAsBytesSync(image);
      }

      final progress = <String>[];
      await const BatchDiffer().run(
        baselineDir: baseline,
        currentDir: current,
        diffOutputDir: Directory('${tempDir.path}/diff'),
        manifestFile: File('${tempDir.path}/manifest.json'),
        site: 'docs',
        baseRef: 'main',
        baselineMetadata: const {
          '/ui': HeaderMetadata(canonical: 'https://docs.flutter.dev/ui/'),
        },
        currentMetadata: const {
          '/ui': HeaderMetadata(canonical: 'https://docs.flutter.dev/ui'),
        },
        onProgress: progress.add,
      );

      expect(
        progress,
        contains(endsWith('Metadata changed: ui@desktop.png (canonical URL)')),
      );
    });

    test('bytesEqualForTesting handles aligned and unaligned offsets', () {
      final baseA = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
      final baseB = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
      expect(bytesEqualForTesting(baseA, baseB), isTrue);

      expect(
        bytesEqualForTesting(
          baseA,
          Uint8List.fromList([1, 2, 3, 4]),
        ),
        isFalse,
      );

      // These views start between 64-bit word boundaries.
      final raw = Uint8List(32);
      for (var i = 0; i < 32; i++) {
        raw[i] = i * 3;
      }
      final unalignedA = Uint8List.sublistView(raw, 3, 19);
      final unalignedB = Uint8List.sublistView(raw, 3, 19);
      expect(bytesEqualForTesting(unalignedA, unalignedB), isTrue);

      final diffCopy = Uint8List.fromList(unalignedA);
      diffCopy[5] = 99;
      expect(bytesEqualForTesting(unalignedA, diffCopy), isFalse);
    });
  });
}
