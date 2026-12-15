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

    test('handles unclosed <mark> tags and apostrophe/nbsp entities', () {
      const html = 'Don&apos;t&nbsp;skip <mark>unclosed';
      final segments = parsePagefindExcerpt(html);

      expect(segments.length, 2);
      expect(segments[0].text, "Don't skip ");
      expect(segments[0].isHighlight, isFalse);
      expect(segments[1].text, 'unclosed');
      expect(segments[1].isHighlight, isTrue);
    });

    test('handles empty input', () {
      expect(parsePagefindExcerpt(''), isEmpty);
    });
  });

  group('SearchIndexSource', () {
    test('round-trips through map serialization including optional', () {
      const source = SearchIndexSource(
        bundlePath: 'https://docs.flutter.dev/pagefind/',
        baseUrl: 'https://docs.flutter.dev',
        label: 'Docs',
        weight: 1.2,
        mergeFilter: {'site': 'Docs'},
        optional: true,
      );

      final decoded = SearchIndexSource.fromMap(source.toMap());
      expect(decoded.bundlePath, source.bundlePath);
      expect(decoded.baseUrl, source.baseUrl);
      expect(decoded.label, source.label);
      expect(decoded.weight, source.weight);
      expect(decoded.mergeFilter, source.mergeFilter);
      expect(decoded.optional, isTrue);
    });
  });

  group('parseSearchHit', () {
    test('filters out empty, same-url, and title-matching sub-results', () {
      final hit = parseSearchHit(
        {
          'url': 'https://docs.flutter.dev/get-started',
          'meta': {'title': 'Get started'},
          'excerpt': 'Intro <mark>text</mark>',
          'filters': {
            'section': ['Guides'],
          },
          'sub_results': [
            {
              'url': 'https://docs.flutter.dev/get-started',
              'title': 'Get started',
            },
            {
              'url': 'https://docs.flutter.dev/get-started#top',
              'title': 'Get started',
            },
            {'url': 'https://docs.flutter.dev/get-started#empty', 'title': ''},
            {
              'url': 'https://docs.flutter.dev/get-started#install',
              'title': 'Install',
              'excerpt': 'Run <mark>flutter</mark>',
            },
          ],
        },
        mergedIndexes: const [
          SearchIndexSource(
            bundlePath: 'https://docs.flutter.dev/pagefind/',
            baseUrl: 'https://docs.flutter.dev',
            mergeFilter: {'site': 'Docs'},
          ),
        ],
      );

      expect(hit.title, 'Get started');
      expect(hit.subResults.length, 1);
      expect(hit.subResults.first.title, 'Install');
      expect(hit.filters['section'], ['Guides']);
      expect(hit.filters['site'], ['Docs']);
    });
  });

  group('parseFilterCounts', () {
    test('parses nested facet count maps safely', () {
      final counts = parseFilterCounts({
        'site': {'Docs': 12, 'Blog': 4},
        'empty': <Object?, Object?>{},
      });

      expect(counts, {
        'site': {'Docs': 12, 'Blog': 4},
      });
    });
  });
}
