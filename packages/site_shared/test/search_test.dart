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

    test('preserves page-level site filter instead of appending label', () {
      final hit = parseSearchHit(
        {
          'url': 'https://flutter.dev/blog/announcing',
          'meta': {'title': 'Announcing'},
          'excerpt': 'Flutter news',
          'filters': {
            'section': ['Blog'],
            'site': ['Flutter Blog'],
          },
        },
        mergedIndexes: const [
          SearchIndexSource(
            bundlePath: 'https://flutter.dev/pagefind/',
            baseUrl: 'https://flutter.dev',
            label: 'flutter.dev',
          ),
        ],
      );

      expect(hit.filters['section'], ['Blog']);
      expect(hit.filters['site'], ['Flutter Blog']);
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

  group('buildPagefindFilterQuery', () {
    test('wraps non-empty facet value lists with Pagefind any semantics', () {
      expect(buildPagefindFilterQuery(null), isEmpty);
      expect(buildPagefindFilterQuery({}), isEmpty);
      expect(
        buildPagefindFilterQuery({
          'site': ['Flutter Docs', 'Dart Docs'],
          'empty': [],
        }),
        {
          'site': {
            'any': ['Flutter Docs', 'Dart Docs'],
          },
        },
      );
    });
  });

  group('sortAndLimitSearchHits', () {
    SearchHit hit(String url) =>
        SearchHit(url: url, title: url, excerptSegments: const []);

    test('produces identical tie-broken order independent of host site', () {
      final fromDocs = sortAndLimitSearchHits(
        [
          (hit: hit('/guide'), score: 1.0),
          (hit: hit('https://dart.dev/language'), score: 1.0),
          (hit: hit('https://flutter.dev/showcase'), score: 1.5),
        ],
        primaryBaseUrl: 'https://docs.flutter.dev',
        maxResults: 3,
      );

      final fromDart = sortAndLimitSearchHits(
        [
          (hit: hit('/language'), score: 1.0),
          (hit: hit('https://docs.flutter.dev/guide'), score: 1.0),
          (hit: hit('https://flutter.dev/showcase'), score: 1.5),
        ],
        primaryBaseUrl: 'https://dart.dev',
        maxResults: 3,
      );

      expect(fromDocs[0].url, 'https://flutter.dev/showcase');
      expect(fromDart[0].url, 'https://flutter.dev/showcase');
      expect(fromDocs[1].url, 'https://dart.dev/language');
      expect(fromDart[1].url, '/language');
      expect(fromDocs[2].url, '/guide');
      expect(fromDart[2].url, 'https://docs.flutter.dev/guide');
    });
  });

  group('extractMaxLocationWeight and rescoreSearchHit', () {
    test('extracts highest weighted_locations weight and defaults to 1.0', () {
      expect(extractMaxLocationWeight({}), 1.0);
      expect(
        extractMaxLocationWeight({
          'weighted_locations': [
            {'weight': 1, 'location': 12},
            {'weight': 10, 'location': 0},
            {'weight': 5.5, 'location': 4},
          ],
        }),
        10.0,
      );
    });

    test(
      'ranks core doc title match above lower-weighted diagnostic title',
      () {
        final coreTitleScore = rescoreSearchHit(
          0.5,
          maxWeight: 10.0,
          title: 'Flutter widget index',
          query: 'widget',
        );
        final diagnosticTitleScore = rescoreSearchHit(
          1.5,
          maxWeight: 2.0,
          title: 'use_key_in_widget_constructors',
          query: 'widget',
        );

        expect(coreTitleScore, greaterThan(diagnosticTitleScore));
      },
    );

    test('ranks heading matches above body-only matches', () {
      final headingScore = rescoreSearchHit(
        1.0,
        maxWeight: 7.0,
        title: 'Layout overview',
        query: 'widget',
      );
      final bodyOnlyScore = rescoreSearchHit(
        2.5,
        maxWeight: 1.0,
        title: 'Unrelated guide',
        query: 'widget',
      );

      expect(headingScore, greaterThan(bodyOnlyScore));
    });

    test(
      'ranks Flutter widget index above Flutter for React Native developers',
      () {
        final widgetIndexScore = rescoreSearchHit(
          0.9,
          maxWeight: 10.0,
          title: 'Flutter widget index',
          query: 'widget',
        );
        final reactNativeScore = rescoreSearchHit(
          1.2,
          maxWeight: 7.0,
          title: 'Flutter for React Native developers',
          query: 'widget',
        );

        expect(widgetIndexScore, greaterThan(reactNativeScore));
      },
    );
  });
}
