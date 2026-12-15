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
      if (!existing.contains(label)) {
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

/// Client wrapper around Pagefind's browser JS API (`/pagefind/pagefind.js`).
final class PagefindClient {
  PagefindClient({
    this.bundlePath = '/pagefind/',
    this.mergedIndexes = const [],
    bool includeOptionalIndexes = false,
  }) : _optionalEnabled = includeOptionalIndexes;

  final String bundlePath;
  final List<SearchIndexSource> mergedIndexes;

  bool _optionalEnabled;
  _PagefindModule? _module;
  Future<_PagefindModule>? _loading;
  final Set<String> _mergedOptionalBundles = {};

  bool get includeOptionalIndexes => _optionalEnabled;

  /// Lazily loads and initializes the Pagefind module and active indexes.
  Future<_PagefindModule> _ensureLoaded() {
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

    await module
        .options({'basePath': normalizedBundle, 'excerptLength': 20}.jsify()!)
        .toDart;

    await Future.wait([
      for (final source in mergedIndexes)
        if (!source.optional || _optionalEnabled)
          _tryMergeIndex(module, source),
    ]);

    _module = module;
    return module;
  }

  Future<void> _tryMergeIndex(
    _PagefindModule module,
    SearchIndexSource source,
  ) async {
    final bundle = source.bundlePath.endsWith('/')
        ? source.bundlePath
        : '${source.bundlePath}/';
    if (source.optional && _mergedOptionalBundles.contains(bundle)) return;

    final mergeOptions = <String, Object?>{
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
  Future<void> setOptionalIndexesEnabled(bool enabled) async {
    if (_optionalEnabled == enabled) return;
    _optionalEnabled = enabled;

    final module = _module;
    if (module == null) return;

    if (enabled) {
      await Future.wait([
        for (final source in mergedIndexes)
          if (source.optional) _tryMergeIndex(module, source),
      ]);
      return;
    }

    if (_mergedOptionalBundles.isEmpty) return;

    try {
      await module.destroy().toDart;
    } catch (_) {
      // Ignore teardown errors and re-initialize cleanly.
    }
    _module = null;
    _loading = null;
    _mergedOptionalBundles.clear();
    await _ensureLoaded();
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
    final options = <String, Object?>{
      if (filters != null && filters.isNotEmpty) 'filters': filters,
    };

    final jsResult = await module
        .debouncedSearch(
          query.toJS,
          options.jsify()!,
          debounceMs.toJS,
        )
        .toDart;

    if (jsResult == null) return null;

    final searchObj = jsResult as _PagefindSearchResult;
    final results = searchObj.results.toDart;
    final totalCount = results.length;
    final slice = results.take(maxResults).toList(growable: false);

    final resolved = await Future.wait(
      slice.map((entry) async {
        try {
          return await entry.data().toDart;
        } catch (_) {
          return null;
        }
      }),
    );

    final hits = <SearchHit>[];
    for (final item in resolved) {
      if (item == null) continue;
      final data = item.dartify();
      if (data is! Map) continue;
      hits.add(parseSearchHit(data, mergedIndexes: mergedIndexes));
    }

    final filterCounts = parseFilterCounts(searchObj.filters.dartify());
    return SearchResponse(
      hits: hits,
      totalCount: totalCount,
      filters: filterCounts,
    );
  }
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
}

extension type _PagefindResultHandle(JSObject _) implements JSObject {
  external JSPromise<JSAny?> data();
}
