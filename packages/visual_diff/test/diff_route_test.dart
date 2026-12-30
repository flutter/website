// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:test/test.dart';
import 'package:visual_diff/visual_diff.dart';

void main() {
  group('DiffRoute', () {
    test('reports changes in any viewport', () {
      final entries = [
        const DiffEntry(
          id: '404@desktop',
          route: '/404',
          viewport: 'desktop',
          filename: '404@desktop.png',
          status: DiffStatus.unchanged,
          diffPercentage: 0.0,
          diffPixels: 0,
          totalPixels: 100000,
          width: 1280,
          height: 800,
        ),
        const DiffEntry(
          id: '404@mobile',
          route: '/404',
          viewport: 'mobile',
          filename: '404@mobile.png',
          status: DiffStatus.changed,
          diffPercentage: 4.9,
          diffPixels: 4900,
          totalPixels: 100000,
          width: 375,
          height: 667,
        ),
        const DiffEntry(
          id: '__root__@desktop',
          route: '/',
          viewport: 'desktop',
          filename: '__root__@desktop.png',
          status: DiffStatus.unchanged,
          diffPercentage: 0.0,
          diffPixels: 0,
          totalPixels: 100000,
          width: 1280,
          height: 800,
        ),
      ];

      final routes = DiffRoute.groupEntries(entries);

      expect(routes.length, equals(2));
      expect(routes.containsKey('/404'), isTrue);
      expect(routes.containsKey('/'), isTrue);

      final route404 = routes['/404']!;
      // The mobile screenshot changed even though the desktop one matches.
      expect(route404.status, equals(DiffStatus.changed));
      expect(route404.hasDiff, isTrue);
      expect(route404.maxDiffPercentage, equals(4.9));
      expect(route404.entryForViewport('desktop')?.viewport, equals('desktop'));
      expect(route404.entryForViewport('mobile')?.viewport, equals('mobile'));

      final rootRoute = routes['/']!;
      expect(rootRoute.status, equals(DiffStatus.unchanged));
      expect(rootRoute.hasDiff, isFalse);
    });
  });
}
