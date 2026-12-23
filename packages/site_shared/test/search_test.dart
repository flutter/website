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

  group('preview origin overrides', () {
    test('parseAllowedPreviewOrigin validates schemes and Firebase hosts', () {
      expect(
        parseAllowedPreviewOrigin(
          'https://flutter-docs-prod--docs-pr1-abc.web.app/some/path',
        ),
        'https://flutter-docs-prod--docs-pr1-abc.web.app',
      );
      expect(
        parseAllowedPreviewOrigin('https://dart-dev--pr42-xyz.web.app/'),
        'https://dart-dev--pr42-xyz.web.app',
      );
      expect(
        parseAllowedPreviewOrigin(
          'https://dartlang-org-dev--pr42.firebaseapp.com',
        ),
        'https://dartlang-org-dev--pr42.firebaseapp.com',
      );
      expect(
        parseAllowedPreviewOrigin('http://localhost:8081/pagefind/'),
        'http://localhost:8081',
      );
      expect(
        parseAllowedPreviewOrigin(
          'https://flutter-arbitrary.web.app',
        ),
        isNull,
      );
      expect(parseAllowedPreviewOrigin('https://evil.example.com'), isNull);
      expect(
        parseAllowedPreviewOrigin('http://flutter-docs-prod--pr1.web.app'),
        isNull,
      );
      expect(
        parseAllowedPreviewOrigin('https://user@flutter-docs-prod.web.app'),
        isNull,
      );
    });

    test('resolvePreviewOverrides is disabled on production hosts', () {
      final session = <String, String>{};
      final overrides = resolvePreviewOverrides(
        currentUri: Uri.parse(
          'https://docs.flutter.dev/?www_preview=https://flutter-dev-230821--pr1.web.app&dart_preview=https://dart-dev--pr2.web.app',
        ),
        isProductionBuild: true,
        readSession: session.remove,
        writeSession: (k, v) => session[k] = v,
        removeSession: session.remove,
      );

      expect(overrides, isEmpty);
      expect(session, isEmpty);
    });

    test('resolvePreviewOverrides parses, stores, recalls, and clears', () {
      final session = <String, String>{};

      final initial = resolvePreviewOverrides(
        currentUri: Uri.parse(
          'https://flutter-docs-prod--pr9.web.app/'
          '?www_preview=https://flutter-dev-230821--pr9.web.app/'
          '&dart_preview=https://dart-dev--pr10.web.app/',
        ),
        isProductionBuild: false,
        readSession: (k) => session[k],
        writeSession: (k, v) => session[k] = v,
        removeSession: session.remove,
      );
      expect(initial, {
        'https://flutter.dev': 'https://flutter-dev-230821--pr9.web.app',
        'https://dart.dev': 'https://dart-dev--pr10.web.app',
      });

      final recalled = resolvePreviewOverrides(
        currentUri: Uri.parse('https://flutter-docs-prod--pr9.web.app/ui'),
        isProductionBuild: true,
        readSession: (k) => session[k],
        writeSession: (k, v) => session[k] = v,
        removeSession: session.remove,
      );
      expect(recalled, initial);

      final cleared = resolvePreviewOverrides(
        currentUri: Uri.parse(
          'https://flutter-docs-prod--pr9.web.app/?dart_preview=',
        ),
        isProductionBuild: true,
        readSession: (k) => session[k],
        writeSession: (k, v) => session[k] = v,
        removeSession: session.remove,
      );
      expect(cleared, {
        'https://flutter.dev': 'https://flutter-dev-230821--pr9.web.app',
      });
      expect(session.containsKey('dart_preview_url'), isFalse);
    });

    test('applyPreviewOverridesToSources rewrites bundles and '
        'preserves API baseUrl', () {
      const sources = [
        SearchIndexSource(
          bundlePath: 'https://docs.flutter.dev/pagefind/',
          baseUrl: 'https://docs.flutter.dev',
          label: 'Flutter Docs',
          optional: true,
        ),
        SearchIndexSource(
          bundlePath: 'https://docs.flutter.dev/pagefind-api/',
          baseUrl: 'https://api.flutter.dev/flutter',
          label: 'Flutter API',
          weight: 0.35,
          optional: true,
        ),
        SearchIndexSource(
          bundlePath: 'https://dart.dev/pagefind/',
          baseUrl: 'https://dart.dev',
          label: 'Dart',
          optional: true,
        ),
        SearchIndexSource(
          bundlePath: 'https://dart.dev/pagefind-api/',
          baseUrl: 'https://api.dart.dev/stable/latest',
          label: 'Dart API',
          weight: 0.35,
          optional: true,
        ),
      ];

      final updated = applyPreviewOverridesToSources(sources, const {
        'https://docs.flutter.dev': 'https://flutter-docs-prod--pr1.web.app',
        'https://dart.dev': 'https://dart-dev--pr2.web.app',
      });

      expect(
        updated[0].bundlePath,
        'https://flutter-docs-prod--pr1.web.app/pagefind/',
      );
      expect(updated[0].baseUrl, 'https://flutter-docs-prod--pr1.web.app');
      expect(
        updated[1].bundlePath,
        'https://flutter-docs-prod--pr1.web.app/pagefind-api/',
      );
      expect(updated[1].baseUrl, 'https://api.flutter.dev/flutter');
      expect(updated[2].bundlePath, 'https://dart-dev--pr2.web.app/pagefind/');
      expect(updated[2].baseUrl, 'https://dart-dev--pr2.web.app');
      expect(
        updated[3].bundlePath,
        'https://dart-dev--pr2.web.app/pagefind-api/',
      );
      expect(updated[3].baseUrl, 'https://api.dart.dev/stable/latest');
    });
  });
}
