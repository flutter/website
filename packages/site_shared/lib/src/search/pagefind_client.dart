// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

/// Configuration for an additional Pagefind index to merge into search results.
final class SearchIndexSource {
  const SearchIndexSource({
    required this.bundlePath,
    this.baseUrl,
    this.label,
    this.weight,
    this.mergeFilter,
    this.optional = false,
  });

  factory SearchIndexSource.fromMap(Map<String, Object?> map) {
    final rawFilter = map['mergeFilter'];
    return SearchIndexSource(
      bundlePath: map['bundlePath']! as String,
      baseUrl: map['baseUrl'] as String?,
      label: map['label'] as String?,
      weight: (map['weight'] as num?)?.toDouble(),
      mergeFilter: rawFilter is Map
          ? {
              for (final entry in rawFilter.entries)
                '${entry.key}': '${entry.value}',
            }
          : null,
      optional: map['optional'] as bool? ?? false,
    );
  }

  /// URL or path to the remote/local Pagefind bundle directory
  /// (e.g. `https://docs.flutter.dev/pagefind/`).
  final String bundlePath;

  /// Optional base URL prepended to relative result URLs from this index.
  final String? baseUrl;

  /// Optional display label for results from this index.
  final String? label;

  /// Optional ranking weight multiplier for this index.
  final double? weight;

  /// Optional Pagefind `mergeFilter` tags attached to results from this index.
  final Map<String, String>? mergeFilter;

  /// Whether this index is only merged when cross-site search is toggled on.
  final bool optional;

  Map<String, Object?> toMap() => {
    'bundlePath': bundlePath,
    if (baseUrl != null) 'baseUrl': baseUrl,
    if (label != null) 'label': label,
    if (weight != null) 'weight': weight,
    if (mergeFilter != null) 'mergeFilter': mergeFilter,
    if (optional) 'optional': optional,
  };
}

/// A text segment in a search excerpt, optionally highlighted.
final class SearchExcerptSegment {
  const SearchExcerptSegment({required this.text, this.isHighlight = false});

  final String text;
  final bool isHighlight;
}

/// A heading-level sub-result within a [SearchHit].
final class SearchSubResult {
  const SearchSubResult({
    required this.title,
    required this.url,
    required this.excerptSegments,
  });

  final String title;
  final String url;
  final List<SearchExcerptSegment> excerptSegments;
}

/// A resolved search result returned by [PagefindClient].
final class SearchHit {
  const SearchHit({
    required this.url,
    required this.title,
    required this.excerptSegments,
    this.subResults = const [],
    this.filters = const {},
  });

  final String url;
  final String title;
  final List<SearchExcerptSegment> excerptSegments;
  final List<SearchSubResult> subResults;
  final Map<String, List<String>> filters;
}

/// The result of a Pagefind search query.
final class SearchResponse {
  const SearchResponse({
    required this.hits,
    required this.totalCount,
    this.filters = const {},
  });

  final List<SearchHit> hits;
  final int totalCount;
  final Map<String, Map<String, int>> filters;
}

/// Parses a Pagefind HTML excerpt (containing `<mark>...</mark>` and basic
/// HTML entities) into safe [SearchExcerptSegment]s.
List<SearchExcerptSegment> parsePagefindExcerpt(String html) {
  if (html.isEmpty) return const [];

  final segments = <SearchExcerptSegment>[];
  var index = 0;

  while (index < html.length) {
    final openTag = html.indexOf('<mark>', index);
    if (openTag < 0) {
      final tail = _decodeEntities(html.substring(index));
      if (tail.isNotEmpty) {
        segments.add(SearchExcerptSegment(text: tail));
      }
      break;
    }

    if (openTag > index) {
      final plain = _decodeEntities(html.substring(index, openTag));
      if (plain.isNotEmpty) {
        segments.add(SearchExcerptSegment(text: plain));
      }
    }

    final markStart = openTag + '<mark>'.length;
    final closeTag = html.indexOf('</mark>', markStart);
    if (closeTag < 0) {
      final rest = _decodeEntities(html.substring(markStart));
      if (rest.isNotEmpty) {
        segments.add(SearchExcerptSegment(text: rest, isHighlight: true));
      }
      break;
    }

    final marked = _decodeEntities(html.substring(markStart, closeTag));
    if (marked.isNotEmpty) {
      segments.add(SearchExcerptSegment(text: marked, isHighlight: true));
    }
    index = closeTag + '</mark>'.length;
  }

  return segments;
}

String _decodeEntities(String input) => input
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&#x27;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&');

/// Parses a raw Pagefind result map into a [SearchHit].
SearchHit parseSearchHit(
  Map<Object?, Object?> data, {
  List<SearchIndexSource> mergedIndexes = const [],
}) {
  final url = data['url'] as String? ?? '';
  final meta = data['meta'];
  final title = meta is Map ? (meta['title'] as String? ?? url) : url;
  final excerpt = data['excerpt'] as String? ?? '';

  final rawSubResults = data['sub_results'];
  final subResults = <SearchSubResult>[];
  if (rawSubResults is List) {
    for (final sub in rawSubResults) {
      if (sub is! Map) continue;
      final subUrl = sub['url'] as String? ?? url;
      final subTitle = sub['title'] as String? ?? '';
      final subExcerpt = sub['excerpt'] as String? ?? '';
      if (subTitle.isEmpty || subUrl == url || subTitle == title) continue;
      subResults.add(
        SearchSubResult(
          title: subTitle,
          url: subUrl,
          excerptSegments: parsePagefindExcerpt(subExcerpt),
        ),
      );
    }
  }

  final rawFilters = data['filters'];
  final filters = <String, List<String>>{};
  if (rawFilters is Map) {
    for (final entry in rawFilters.entries) {
      final key = '${entry.key}';
      final val = entry.value;
      if (val is List) {
        filters[key] = [for (final v in val) '$v'];
      }
    }
  }

  for (final source in mergedIndexes) {
    final base = source.baseUrl;
    if (base == null || !url.startsWith(base)) continue;

    if (source.mergeFilter case final mergeFilter?) {
      for (final entry in mergeFilter.entries) {
        final existing = filters.putIfAbsent(entry.key, () => []);
        if (!existing.contains(entry.value)) {
          existing.add(entry.value);
        }
      }
    } else if (source.label case final label?) {
      final existing = filters.putIfAbsent('site', () => []);
      if (existing.isEmpty) {
        existing.add(label);
      }
    }
  }

  return SearchHit(
    url: url,
    title: title,
    excerptSegments: parsePagefindExcerpt(excerpt),
    subResults: subResults,
    filters: filters,
  );
}

/// Sorts [entries] deterministically by descending score with a canonical URL
/// tie-breaker so cross-site ranking is independent of which site is primary.
List<({SearchHit hit, double score})> sortSearchHitEntries(
  List<({SearchHit hit, double score})> entries, {
  String? primaryBaseUrl,
}) {
  if (entries.isEmpty) return const [];

  final normalizedBase = primaryBaseUrl?.replaceFirst(RegExp(r'/+$'), '');
  String canonicalUrl(String url) {
    if (normalizedBase == null ||
        normalizedBase.isEmpty ||
        !url.startsWith('/')) {
      return url;
    }
    return '$normalizedBase$url';
  }

  return entries.toList(growable: false)..sort((a, b) {
    final scoreDiff = b.score - a.score;
    if (scoreDiff.abs() > 1e-9) {
      return scoreDiff > 0 ? 1 : -1;
    }
    return canonicalUrl(a.hit.url).compareTo(canonicalUrl(b.hit.url));
  });
}

final RegExp _searchTokenPattern = RegExp(r'[a-z0-9_]+');

/// Extracts the highest matched term weight from a Pagefind result payload's
/// `weighted_locations` array, defaulting to `1.0` (body text) when absent.
double extractMaxLocationWeight(Map<Object?, Object?> data) {
  final rawLocations = data['weighted_locations'];
  if (rawLocations is! List) return 1.0;

  var maxWeight = 0.0;
  for (final entry in rawLocations) {
    if (entry is! Map) continue;
    final weight = entry['weight'];
    if (weight is num) {
      final value = weight.toDouble();
      if (value > maxWeight) {
        maxWeight = value;
      }
    }
  }
  return maxWeight > 0 ? maxWeight : 1.0;
}

/// Reweights a raw Pagefind score using the highest matched element weight and
/// query-to-title coverage.
///
/// Build-time heading weighting scales `<span data-pagefind-meta="title">`
/// and `<h1>`–`<h6>` weights proportionally to each page's base weight
/// (`10×` for titles/`<h1>`, `7×` for `<h2>`, down to `1×` for body text),
/// while `metaWeights.title` is set to `0.0` so low-weight pages cannot bypass
/// page weights with an unscaled title boost.
double rescoreSearchHit(
  double score, {
  required double maxWeight,
  required String title,
  required String query,
}) {
  if (score <= 0) return 0.0;

  var multiplier = maxWeight <= 1.01 ? 0.45 : (1.0 + 0.35 * maxWeight);
  final normalizedQuery = query.trim().toLowerCase();
  final normalizedTitle = title.trim().toLowerCase();

  if (normalizedQuery.isNotEmpty && normalizedTitle.isNotEmpty) {
    final queryTokens = _searchTokenPattern
        .allMatches(normalizedQuery)
        .map((m) => m.group(0)!)
        .toList(growable: false);
    final titleTokens = _searchTokenPattern
        .allMatches(normalizedTitle)
        .map((m) => m.group(0)!)
        .toList(growable: false);

    if (queryTokens.isNotEmpty && titleTokens.isNotEmpty) {
      final allTokensInTitle = queryTokens.every(
        (qt) => titleTokens.any((tt) => tt.startsWith(qt) || qt.startsWith(tt)),
      );
      if (allTokensInTitle) {
        multiplier *= 1.0 + 0.15 * maxWeight;
      }
    }

    if (normalizedTitle == normalizedQuery) {
      multiplier *= 1.5;
    }
  }

  return score * multiplier;
}

/// Sorts [entries] deterministically and returns at most [maxResults] hits.
List<SearchHit> sortAndLimitSearchHits(
  List<({SearchHit hit, double score})> entries, {
  String? primaryBaseUrl,
  int maxResults = 16,
}) {
  if (entries.isEmpty || maxResults <= 0) return const [];
  final sorted = sortSearchHitEntries(entries, primaryBaseUrl: primaryBaseUrl);
  return [
    for (final entry in sorted.take(maxResults)) entry.hit,
  ];
}

/// Parses a raw Pagefind filter-counts map.
Map<String, Map<String, int>> parseFilterCounts(Object? raw) {
  if (raw is! Map) return const {};
  final parsed = <String, Map<String, int>>{};
  for (final entry in raw.entries) {
    final facetName = '${entry.key}';
    final facetValues = entry.value;
    if (facetValues is! Map) continue;
    final counts = <String, int>{};
    for (final valueEntry in facetValues.entries) {
      final count = valueEntry.value;
      if (count is num) {
        counts['${valueEntry.key}'] = count.toInt();
      }
    }
    if (counts.isNotEmpty) {
      parsed[facetName] = counts;
    }
  }
  return parsed;
}

/// Converts UI facet selections `{facet: values}` into Pagefind's filter query
/// shape using `{any: values}` per facet so selecting multiple categories
/// within a facet returns results matching any selected category.
Map<String, Object?> buildPagefindFilterQuery(
  Map<String, List<String>>? filters,
) {
  if (filters == null || filters.isEmpty) return const {};
  return {
    for (final entry in filters.entries)
      if (entry.value.isNotEmpty) entry.key: {'any': entry.value},
  };
}

/// Client wrapper around Pagefind's browser JS API (`/pagefind/pagefind.js`).
///
/// ## Indexing and ranking conventions
///
/// Each site opts indexable pages into Pagefind with `data-pagefind-body`,
/// sets `data-pagefind-weight` directly in its Jaspr layouts, and excludes
/// navigation chrome (`data-pagefind-ignore="all"`) as well as pages marked
/// `noindex: true` or `sitemap: false`.
///
/// Each page carries both a single-site `section:<name>` filter and a
/// cross-site `site:<name>` filter (`Flutter Docs`, `Flutter Blog`,
/// `Dart Docs`, `Dart Blog`, or `Flutter`).
///
/// When **Search across sites** is enabled:
///
/// - All three indexes (`docs.flutter.dev`, `flutter.dev`, `dart.dev`) are
///   merged with equal `indexWeight` (`1.0`).
/// - During indexing, `dash_site` scales heading and title weights
///   proportionally to each page's `data-pagefind-weight` (`h1`/title:
///   `10×`, `h2`: `7×`, `h3`: `5.5×`, `h4`: `4×`, `h5`: `3×`, `h6`: `2×`,
///   clamped at Pagefind's `10.0` maximum).
/// - Runtime `ranking` (`termSaturation: 0.35`, `termFrequency: 0.05`,
///   `pageLength: 0.15`, `metaWeights.title: 0.0`) is paired with client-side
///   rescoring ([rescoreSearchHit]) over the initial candidate batch so
///   higher-weighted title/heading matches outrank body-only and low-weight
///   hits while counteracting per-index IDF skew.
/// - Score ties are broken deterministically by ascending canonical URL so
///   result ordering is independent of the current host site.
///
/// Page weight guidelines across sites (default is `1.0`):
///
/// | Site | Content category | Weight |
/// | --- | --- | --- |
/// | `docs.flutter.dev` | Core docs, guides, AI, `/flutter-for/...` | `1.0` |
/// | `docs.flutter.dev` | Learn pages (`/learn/...`) | `0.8` |
/// | `docs.flutter.dev` | Glossary (`/resources/glossary`) | `0.35` |
/// | `docs.flutter.dev` | Breaking changes & release notes | `0.25` |
/// | `docs.flutter.dev` | Obsolete pages (`obsolete: true`) | `0.1` |
/// | `flutter.dev` | Core product & marketing pages | `1.0` |
/// | `flutter.dev` | Blog posts (`/blog/...`) | `0.7` |
/// | `flutter.dev` | Showcase case studies (`/showcase/...`) | `0.6` |
/// | `flutter.dev` | Blog & showcase index pages | `0.25` |
/// | `dart.dev` | Homepage, core docs, overview | `1.0` |
/// | `dart.dev` | Learn pages (`/learn/...`) | `0.8` |
/// | `dart.dev` | Blog posts (`/blog/...`) | `0.7` |
/// | `dart.dev` | Glossary (`/resources/glossary`) | `0.35` |
/// | `dart.dev` | Breaking changes, changelog, & blog index | `0.25` |
/// | `dart.dev` | Diagnostics & individual linter rules | `0.2` |
/// | `dart.dev` | All linter rules index (`/tools/linter-rules/all`) | `0.15` |
/// | `dart.dev` | Obsolete pages (`obsolete: true`) | `0.1` |
final class PagefindClient {
  PagefindClient({
    this.bundlePath = '/pagefind/',
    this.primaryBaseUrl,
    this.primaryCrossSiteFilter,
    this.mergedIndexes = const [],
    bool includeOptionalIndexes = false,
  }) : _optionalEnabled = includeOptionalIndexes;

  final String bundlePath;

  /// Canonical base URL of the host index, used only for deterministic
  /// cross-site tie-breaking while preserving relative on-site URLs.
  final String? primaryBaseUrl;

  /// Optional synthetic filter added to the host index when cross-site
  /// search is active (e.g. `{'site': 'Flutter Docs'}`).
  final Map<String, String>? primaryCrossSiteFilter;

  final List<SearchIndexSource> mergedIndexes;

  bool _optionalEnabled;
  bool _primaryFilterApplied = false;
  _PagefindModule? _module;
  Future<_PagefindModule>? _loading;
  Future<void> _optionalLock = Future<void>.value();
  final Set<String> _mergedOptionalBundles = {};
  int _activeSearchId = 0;
  String _activeQuery = '';
  List<_PagefindResultHandle> _remainingHandles = const [];
  List<({SearchHit hit, double score})> _bufferedEntries = [];

  bool get includeOptionalIndexes => _optionalEnabled;
  bool get hasMoreResults =>
      _bufferedEntries.isNotEmpty || _remainingHandles.isNotEmpty;

  /// Lazily loads and initializes the Pagefind module and active indexes.
  Future<_PagefindModule> _ensureLoaded() =>
      _optionalLock.then((_) => _ensureModuleReady());

  Future<_PagefindModule> _ensureModuleReady() {
    if (_module case final loaded?) return Future.value(loaded);
    return _loading ??= _loadModule().catchError((Object error, StackTrace st) {
      _loading = null;
      Error.throwWithStackTrace(error, st);
    });
  }

  Future<_PagefindModule> _loadModule() async {
    final normalizedBundle = bundlePath.endsWith('/')
        ? bundlePath
        : '$bundlePath/';
    final moduleUrl = '${normalizedBundle}pagefind.js';

    final jsModule = await importModule(moduleUrl.toJS).toDart;
    final module = jsModule as _PagefindModule;

    final applyPrimaryFilter =
        _optionalEnabled &&
        primaryCrossSiteFilter != null &&
        primaryCrossSiteFilter!.isNotEmpty;
    await module
        .options(
          {
            'basePath': normalizedBundle,
            'excerptLength': 20,
            'ranking': _defaultRankingOptions,
            if (applyPrimaryFilter) 'mergeFilter': primaryCrossSiteFilter,
          }.jsify()!,
        )
        .toDart;
    _primaryFilterApplied = applyPrimaryFilter;

    await Future.wait([
      for (final source in mergedIndexes)
        if (!source.optional || _optionalEnabled)
          _tryMergeIndex(module, source),
    ]);

    // Preload Pagefind filter chunks across all active indexes so subsequent
    // `debouncedSearch()` calls always populate `filters` counts.
    await _preloadFilterChunks(module);

    _module = module;
    return module;
  }

  Future<void> _preloadFilterChunks(_PagefindModule module) async {
    try {
      await module.filters().toDart;
    } catch (_) {
      // Non-fatal: `loadFilters()` or subsequent searches will surface any
      // real index error.
    }
  }

  static const Map<String, Object?> _defaultRankingOptions = {
    'termSaturation': 0.35,
    'termFrequency': 0.05,
    'pageLength': 0.15,
    'metaWeights': {
      'title': 0.0,
      'image': 0.0,
      'image_alt': 0.0,
    },
  };

  Future<void> _tryMergeIndex(
    _PagefindModule module,
    SearchIndexSource source,
  ) async {
    final bundle = source.bundlePath.endsWith('/')
        ? source.bundlePath
        : '${source.bundlePath}/';
    if (source.optional && _mergedOptionalBundles.contains(bundle)) return;

    final mergeOptions = <String, Object?>{
      'excerptLength': 20,
      'ranking': _defaultRankingOptions,
      if (source.baseUrl != null) 'baseUrl': source.baseUrl,
      if (source.weight != null) 'indexWeight': source.weight,
      if (source.mergeFilter != null) 'mergeFilter': source.mergeFilter,
    };
    try {
      // Preflight `pagefind-entry.json` before calling `mergeIndex`:
      // Pagefind pushes the new instance into `this.instances` before
      // `init()` completes, so a failed `mergeIndex()` leaves a broken
      // instance that breaks subsequent `filters()` and `search()` calls.
      final probe = await web.window
          .fetch('${bundle}pagefind-entry.json'.toJS)
          .toDart;
      if (!probe.ok) return;
      await module.mergeIndex(bundle.toJS, mergeOptions.jsify()!).toDart;
      if (source.optional) {
        _mergedOptionalBundles.add(bundle);
      }
    } catch (_) {
      // Remote index unavailable (e.g., not yet deployed or offline);
      // keep primary index search functional.
    }
  }

  /// Toggles whether `optional` [mergedIndexes] are included in searches.
  ///
  /// Turning optional indexes on lazily merges them without reloading the
  /// primary index; turning them off destroys and re-initializes the module
  /// (served from browser HTTP cache) so merged results and facets are removed.
  /// Concurrent toggles are serialized so index teardown and loading never
  /// interleave.
  Future<void> setOptionalIndexesEnabled(bool enabled) {
    final next = _optionalLock.then(
      (_) => _setOptionalIndexesEnabledImpl(enabled),
    );
    _optionalLock = next.catchError((Object _) {});
    return next;
  }

  Future<void> _setOptionalIndexesEnabledImpl(bool enabled) async {
    if (_optionalEnabled == enabled) return;
    final previous = _optionalEnabled;
    _optionalEnabled = enabled;

    if (_module == null && _loading == null) return;
    try {
      final module = await _ensureModuleReady();

      if (enabled) {
        if (primaryCrossSiteFilter case final primaryFilter?
            when primaryFilter.isNotEmpty && !_primaryFilterApplied) {
          await module.options({'mergeFilter': primaryFilter}.jsify()!).toDart;
          _primaryFilterApplied = true;
        }
        await Future.wait([
          for (final source in mergedIndexes)
            if (source.optional) _tryMergeIndex(module, source),
        ]);
        _activeSearchId++;
        _remainingHandles = const [];
        _bufferedEntries = [];
        await _preloadFilterChunks(module);
        return;
      }

      if (_mergedOptionalBundles.isEmpty && !_primaryFilterApplied) return;

      try {
        await module.destroy().toDart;
      } catch (_) {
        // Ignore teardown errors and re-initialize cleanly.
      } finally {
        _module = null;
        _loading = null;
        _primaryFilterApplied = false;
        _mergedOptionalBundles.clear();
        _activeSearchId++;
        _remainingHandles = const [];
        _bufferedEntries = [];
      }
      await _ensureModuleReady();
    } catch (_) {
      _optionalEnabled = previous;
      rethrow;
    }
  }

  /// Ensures Pagefind is loaded and returns available filter facets.
  Future<Map<String, Map<String, int>>> loadFilters() async {
    final module = await _ensureLoaded();
    final raw = (await module.filters().toDart).dartify();
    return parseFilterCounts(raw);
  }

  /// Executes a debounced Pagefind search.
  ///
  /// Returns `null` if superseded by a newer search call during the debounce
  /// window.
  Future<SearchResponse?> debouncedSearch(
    String query, {
    Map<String, List<String>>? filters,
    int debounceMs = 150,
    int maxResults = 16,
  }) async {
    final module = await _ensureLoaded();
    final filterQuery = buildPagefindFilterQuery(filters);
    final options = <String, Object?>{
      if (filterQuery.isNotEmpty) 'filters': filterQuery,
    };

    final jsResult = await module
        .debouncedSearch(
          query.toJS,
          options.jsify()!,
          debounceMs.toJS,
        )
        .toDart;

    if (jsResult == null || !identical(module, _module)) return null;

    final searchObj = jsResult as _PagefindSearchResult;
    final results = searchObj.results.toDart;
    final totalCount = results.length;

    final searchId = ++_activeSearchId;
    _activeQuery = query;
    _remainingHandles = results;
    _bufferedEntries = [];

    final initialFetchCount = maxResults * 3;
    final hits = await _takeNextPage(
      maxResults,
      searchId,
      minFetchCount: initialFetchCount,
    );
    if (searchId != _activeSearchId) return null;

    final totalCounts = parseFilterCounts(searchObj.totalFilters.dartify());
    final filterCounts = totalCounts.isNotEmpty
        ? totalCounts
        : parseFilterCounts(searchObj.filters.dartify());
    return SearchResponse(
      hits: hits,
      totalCount: totalCount,
      filters: filterCounts,
    );
  }

  /// Fetches the next batch of up to [count] results for the active query.
  Future<List<SearchHit>> loadMoreHits({int count = 16}) {
    if (!hasMoreResults || count <= 0) return Future.value(const []);
    return _takeNextPage(count, _activeSearchId);
  }

  Future<List<SearchHit>> _takeNextPage(
    int count,
    int searchId, {
    int? minFetchCount,
  }) async {
    if (count <= 0) return const [];

    if (_bufferedEntries.length < count && _remainingHandles.isNotEmpty) {
      final remaining = _remainingHandles;
      final needed = count - _bufferedEntries.length;
      final targetFetch = minFetchCount != null && minFetchCount > needed
          ? minFetchCount
          : needed;

      // Fetch past `targetFetch` when scores tie at the batch boundary (and
      // expand the initial candidate pool) so cross-site IDF differences and
      // score ties produce consistent orderings after client-side rescoring.
      var fetchCount = remaining.length < targetFetch
          ? remaining.length
          : targetFetch;
      if (remaining.length > fetchCount && fetchCount > 0) {
        final cutoffScore = remaining[fetchCount - 1].score ?? 0.0;
        final maxFetch = remaining.length < fetchCount + 24
            ? remaining.length
            : fetchCount + 24;
        while (fetchCount < maxFetch &&
            ((remaining[fetchCount].score ?? 0.0) - cutoffScore).abs() <=
                1e-9) {
          fetchCount++;
        }
      }

      final batch = remaining.take(fetchCount).toList(growable: false);
      _remainingHandles = remaining.skip(fetchCount).toList(growable: false);

      final resolved = await Future.wait(
        batch.map((entry) async {
          try {
            return (
              raw: await entry.data().toDart,
              score: entry.score ?? 0.0,
            );
          } catch (_) {
            return null;
          }
        }),
      );

      if (searchId != _activeSearchId) return const [];

      for (final item in resolved) {
        if (item == null || item.raw == null) continue;
        final data = item.raw!.dartify();
        if (data is! Map) continue;
        final hit = parseSearchHit(data, mergedIndexes: mergedIndexes);
        final maxWeight = extractMaxLocationWeight(data);
        final adjustedScore = rescoreSearchHit(
          item.score,
          maxWeight: maxWeight,
          title: hit.title,
          query: _activeQuery,
        );
        _bufferedEntries.add((
          hit: hit,
          score: adjustedScore,
        ));
      }
    }

    if (searchId != _activeSearchId || _bufferedEntries.isEmpty) {
      return const [];
    }

    final sorted = sortSearchHitEntries(
      _bufferedEntries,
      primaryBaseUrl: primaryBaseUrl,
    );
    final takeCount = sorted.length < count ? sorted.length : count;
    _bufferedEntries = sorted.skip(takeCount).toList();
    return [
      for (var i = 0; i < takeCount; i++) sorted[i].hit,
    ];
  }
}

/// Canonical site origins mapped to their runtime preview query parameter
/// and `sessionStorage` key for cross-site staging links.
const Map<String, ({String queryParam, String storageKey})> _previewTargets = {
  'https://docs.flutter.dev': (
    queryParam: 'docs_preview',
    storageKey: 'docs_preview_url',
  ),
  'https://flutter.dev': (
    queryParam: 'www_preview',
    storageKey: 'www_preview_url',
  ),
  'https://dart.dev': (
    queryParam: 'dart_preview',
    storageKey: 'dart_preview_url',
  ),
};

/// Whether [currentUri] is allowed to honor staging query-parameter overrides.
///
/// Only active on non-production builds, Firebase preview channels, or local
/// loopback hosts so production sites never accept arbitrary override URLs.
bool isPreviewOverrideAllowedHost(
  Uri currentUri, {
  required bool isProductionBuild,
}) {
  final host = currentUri.host.toLowerCase();
  return !isProductionBuild ||
      host.endsWith('.web.app') ||
      host.endsWith('.firebaseapp.com') ||
      host == 'localhost' ||
      host == '127.0.0.1';
}

const List<String> _allowedPreviewProjectIds = [
  'flutter-docs-prod',
  'flutter-dev-230821',
  'flutter-website-dt-staging',
  'dart-dev',
  'dart-dev-staging-0',
  'dart-dev-staging-1',
  'dartlang-org-dev',
];

bool _matchesAllowedPreviewProjectHost(String host) {
  final String prefix;
  if (host.endsWith('.web.app')) {
    prefix = host.substring(0, host.length - '.web.app'.length);
  } else if (host.endsWith('.firebaseapp.com')) {
    prefix = host.substring(0, host.length - '.firebaseapp.com'.length);
  } else {
    return false;
  }
  return _allowedPreviewProjectIds.any(
    (project) => prefix == project || prefix.startsWith('$project--'),
  );
}

/// Validates and normalizes [raw] as a safe staging preview origin.
///
/// Accepts HTTPS Firebase Hosting preview origins for known Flutter/Dart
/// hosting projects and HTTP(S) `localhost` / `127.0.0.1` origins.
String? parseAllowedPreviewOrigin(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null || !uri.hasAuthority || uri.userInfo.isNotEmpty) {
    return null;
  }
  final host = uri.host.toLowerCase();
  final isLocal = host == 'localhost' || host == '127.0.0.1';
  final validScheme =
      uri.scheme == 'https' || (uri.scheme == 'http' && isLocal);
  final validFirebaseHost = _matchesAllowedPreviewProjectHost(host);
  if (!validScheme || (!validFirebaseHost && !isLocal)) return null;
  return uri.origin;
}

/// Resolves active runtime preview origin overrides keyed by canonical origin
/// (`https://docs.flutter.dev`, `https://flutter.dev`, `https://dart.dev`).
///
/// Reads `?docs_preview=`, `?www_preview=`, and `?dart_preview=` from
/// [currentUri], persisting valid values (or clearing empty ones) via
/// `sessionStorage` callbacks when [isPreviewOverrideAllowedHost] permits it.
Map<String, String> resolvePreviewOverrides({
  required Uri currentUri,
  required bool isProductionBuild,
  String? Function(String key)? readSession,
  void Function(String key, String value)? writeSession,
  void Function(String key)? removeSession,
}) {
  if (!isPreviewOverrideAllowedHost(
    currentUri,
    isProductionBuild: isProductionBuild,
  )) {
    return const {};
  }

  final overrides = <String, String>{};
  for (final MapEntry(key: canonicalOrigin, value: target)
      in _previewTargets.entries) {
    final queryValue = currentUri.queryParameters[target.queryParam];
    if (queryValue != null) {
      final trimmed = queryValue.trim();
      if (trimmed.isEmpty) {
        removeSession?.call(target.storageKey);
        continue;
      }
      if (parseAllowedPreviewOrigin(trimmed) case final normalized?) {
        writeSession?.call(target.storageKey, normalized);
        overrides[canonicalOrigin] = normalized;
        continue;
      }
    }

    final stored = readSession?.call(target.storageKey);
    if (stored != null) {
      if (parseAllowedPreviewOrigin(stored) case final normalized?) {
        overrides[canonicalOrigin] = normalized;
      }
    }
  }
  return overrides;
}

/// Rewrites [sources] to point at any overridden staging origins in
/// [previewOverrides], preserving non-target `baseUrl`s (such as API docs).
List<SearchIndexSource> applyPreviewOverridesToSources(
  List<SearchIndexSource> sources,
  Map<String, String> previewOverrides,
) {
  if (previewOverrides.isEmpty) return sources;
  return [
    for (final source in sources)
      _applyPreviewOverrideToSource(source, previewOverrides),
  ];
}

SearchIndexSource _applyPreviewOverrideToSource(
  SearchIndexSource source,
  Map<String, String> previewOverrides,
) {
  var updatedBundlePath = source.bundlePath;
  var updatedBaseUrl = source.baseUrl;

  for (final MapEntry(:key, :value) in previewOverrides.entries) {
    if (source.bundlePath.startsWith('$key/')) {
      updatedBundlePath = '$value${source.bundlePath.substring(key.length)}';
    }
    if (source.baseUrl == key) {
      updatedBaseUrl = value;
    } else if (source.baseUrl != null && source.baseUrl!.startsWith('$key/')) {
      updatedBaseUrl = '$value${source.baseUrl!.substring(key.length)}';
    }
  }

  if (updatedBundlePath == source.bundlePath &&
      updatedBaseUrl == source.baseUrl) {
    return source;
  }
  return SearchIndexSource(
    bundlePath: updatedBundlePath,
    baseUrl: updatedBaseUrl,
    label: source.label,
    weight: source.weight,
    mergeFilter: source.mergeFilter,
    optional: source.optional,
  );
}

extension type _PagefindModule(JSObject _) implements JSObject {
  external JSPromise<JSAny?> options(JSAny options);
  external JSPromise<JSAny?> mergeIndex(JSString bundlePath, JSAny options);
  external JSPromise<JSAny?> filters();
  external JSPromise<JSAny?> destroy();
  external JSPromise<JSAny?> debouncedSearch(
    JSString query,
    JSAny options,
    JSNumber debounceMs,
  );
}

extension type _PagefindSearchResult(JSObject _) implements JSObject {
  external JSArray<_PagefindResultHandle> get results;
  external JSAny? get filters;
  external JSAny? get totalFilters;
}

extension type _PagefindResultHandle(JSObject _) implements JSObject {
  external double? get score;
  external JSPromise<JSAny?> data();
}
