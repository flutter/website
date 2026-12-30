// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:test/test.dart';
import 'package:visual_diff/visual_diff.dart';

void main() {
  group('SiteContentHashes', () {
    late Directory tempDir;
    late Directory buildDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('content_hasher_test_');
      buildDir = Directory(path.join(tempDir.path, 'build'))..createSync();

      File(path.join(buildDir.path, 'styles.css')).writeAsStringSync(
        'body { margin: 0; }',
      );
      File(path.join(buildDir.path, 'main.js')).writeAsStringSync(
        'console.log("hello");',
      );

      File(path.join(buildDir.path, 'index.html')).writeAsStringSync(
        '<html><body><h1>Home</h1></body></html>',
      );
      final cookbookDir = Directory(path.join(buildDir.path, 'cookbook'))
        ..createSync();
      File(path.join(cookbookDir.path, 'index.html')).writeAsStringSync(
        '<html><body><h1>Cookbook</h1></body></html>',
      );
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('produces the same hash until the CSS changes', () {
      final hash1 = SiteContentHashes.computeGlobalAssetsHash(buildDir);
      final hash2 = SiteContentHashes.computeGlobalAssetsHash(buildDir);
      expect(hash1, isNotEmpty);
      expect(hash1, equals(hash2));

      File(path.join(buildDir.path, 'styles.css')).writeAsStringSync(
        'body { margin: 8px; }',
      );
      final hash3 = SiteContentHashes.computeGlobalAssetsHash(buildDir);
      expect(hash3, isNot(equals(hash1)));
    });

    test('locates the HTML file for each route', () {
      final rootFile = SiteContentHashes.resolveRouteHtmlFile(buildDir, '/');
      expect(rootFile, isNotNull);
      expect(rootFile!.path, endsWith('index.html'));

      final cookbookFile = SiteContentHashes.resolveRouteHtmlFile(
        buildDir,
        '/cookbook',
      );
      expect(cookbookFile, isNotNull);
      expect(cookbookFile!.path, endsWith(path.join('cookbook', 'index.html')));

      final nonexistent = SiteContentHashes.resolveRouteHtmlFile(
        buildDir,
        '/nonexistent',
      );
      expect(nonexistent, isNull);
    });

    test('hashes the HTML of a page with the CSS', () {
      String? hashPage(String route) => SiteContentHashes.computePageHash(
        buildDir,
        route,
        globalAssetsHash: SiteContentHashes.computeGlobalAssetsHash(buildDir),
      );

      final home = hashPage('/');
      final cookbook = hashPage('/cookbook');
      expect(home, isNotNull);
      expect(cookbook, isNot(home));
      expect(hashPage('/nonexistent'), isNull);

      File(path.join(buildDir.path, 'index.html')).writeAsStringSync('New');
      expect(hashPage('/'), isNot(home));
      expect(hashPage('/cookbook'), cookbook);

      File(path.join(buildDir.path, 'styles.css')).writeAsStringSync('p {}');
      expect(hashPage('/cookbook'), isNot(cookbook));
    });

    test('saves and loads hashes as JSON', () {
      const hashes = SiteContentHashes(
        snapshotHashes: {'cookbook@desktop.png': 'abc'},
      );
      final file = File(path.join(tempDir.path, 'hashes.json'));
      hashes.saveToFile(file);
      expect(
        SiteContentHashes.loadFromFile(file)?.snapshotHashes,
        hashes.snapshotHashes,
      );
    });

    test('copies hashes only for the specified screenshots', () {
      final from = Directory(path.join(tempDir.path, 'from'));
      final to = Directory(path.join(tempDir.path, 'to'));
      const SiteContentHashes(
        snapshotHashes: {'a@desktop.png': 'new', 'b@desktop.png': 'new'},
      ).saveToFile(SiteContentHashes.fileIn(from));
      const SiteContentHashes(
        snapshotHashes: {
          'a@desktop.png': 'old',
          'a@mobile.png': 'old',
          'c@desktop.png': 'old',
        },
      ).saveToFile(SiteContentHashes.fileIn(to));

      SiteContentHashes.copyHashes(
        ['a@desktop.png', 'c@desktop.png'],
        from: from,
        to: to,
      );
      expect(
        SiteContentHashes.loadFromFile(
          SiteContentHashes.fileIn(to),
        )?.snapshotHashes,
        {'a@desktop.png': 'new', 'a@mobile.png': 'old'},
      );
    });
  });
}
