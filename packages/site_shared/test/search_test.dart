// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:site_shared/search.dart';
import 'package:test/test.dart';

void main() {
  group('parsePagefindExcerpt', () {
    test('splits <mark> segments and decodes HTML entities', () {
      const html = 'Build &lt;apps&gt; with <mark>Flutter</mark> &amp; Dart.';
      final segments = parsePagefindExcerpt(html);

      expect(segments.length, 3);
      expect(segments[0].text, 'Build <apps> with ');
      expect(segments[0].isHighlight, isFalse);
      expect(segments[1].text, 'Flutter');
      expect(segments[1].isHighlight, isTrue);
      expect(segments[2].text, ' & Dart.');
      expect(segments[2].isHighlight, isFalse);
    });

    test('handles empty input', () {
      expect(parsePagefindExcerpt(''), isEmpty);
    });
  });

  group('SearchIndexSource', () {
    test('round-trips through map serialization', () {
      const source = SearchIndexSource(
        bundlePath: 'https://docs.flutter.dev/pagefind/',
        baseUrl: 'https://docs.flutter.dev',
        label: 'Docs',
        weight: 1.2,
        mergeFilter: {'site': 'Docs'},
      );

      final decoded = SearchIndexSource.fromMap(source.toMap());
      expect(decoded.bundlePath, source.bundlePath);
      expect(decoded.baseUrl, source.baseUrl);
      expect(decoded.label, source.label);
      expect(decoded.weight, source.weight);
      expect(decoded.mergeFilter, source.mergeFilter);
    });
  });
}
