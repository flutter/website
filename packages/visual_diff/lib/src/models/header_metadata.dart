// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:meta/meta.dart';

/// The page title, canonical URL, and meta tags for one route.
@immutable
final class HeaderMetadata {
  /// The text of the page's `<title>` element.
  final String title;

  /// The `<link rel="canonical" href="...">` value, if present.
  final String? canonical;

  /// The content of each `<meta>` tag, keyed by its `name`, `property`,
  /// or `http-equiv` attribute.
  ///
  /// For example, `<meta property="og:title" content="Flutter">`
  /// maps `og:title` to `Flutter`.
  final Map<String, String> meta;

  /// Creates page metadata with the specified values.
  const HeaderMetadata({
    this.title = '',
    this.canonical,
    this.meta = const {},
  });

  /// Converts this metadata to a JSON-encodable map.
  Map<String, Object?> toJson() => {
    'title': title,
    'canonical': ?canonical,
    'meta': meta,
  };

  /// Creates page metadata from [json] in the format produced by [toJson].
  factory HeaderMetadata.fromJson(Map<String, Object?> json) => HeaderMetadata(
    title: json['title'] as String? ?? '',
    canonical: json['canonical'] as String?,
    meta:
        (json['meta'] as Map<String, Object?>?)?.map(
          (k, v) => MapEntry(k, v.toString()),
        ) ??
        const {},
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HeaderMetadata &&
          runtimeType == other.runtimeType &&
          title == other.title &&
          canonical == other.canonical &&
          _mapsEqual(meta, other.meta);

  @override
  int get hashCode => Object.hash(
    title,
    canonical,
    Object.hashAllUnordered(
      meta.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  static bool _mapsEqual(Map<String, String> a, Map<String, String> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (b[key] != a[key]) return false;
    }
    return true;
  }
}

/// The kind of change to a metadata field.
enum HeaderPropertyChangeType {
  /// Only the current build has the field.
  added,

  /// Only the baseline has the field.
  removed,

  /// The baseline and current build have different values for the field.
  modified,
}

/// A change to the value of a metadata field.
@immutable
final class HeaderPropertyDiff {
  /// The kind of change.
  final HeaderPropertyChangeType type;

  /// The baseline value, or `null` if the field was added.
  final String? baseline;

  /// The current value, or `null` if the field was removed.
  final String? current;

  /// Creates a change with the specified values.
  const HeaderPropertyDiff({
    required this.type,
    this.baseline,
    this.current,
  });

  /// Converts this change to a JSON-encodable map.
  Map<String, Object?> toJson() => {
    'type': type.name,
    'baseline': ?baseline,
    'current': ?current,
  };

  /// Creates a change from [json] in the format produced by [toJson].
  factory HeaderPropertyDiff.fromJson(Map<String, Object?> json) =>
      HeaderPropertyDiff(
        type: HeaderPropertyChangeType.values.byName(
          json['type'] as String? ?? 'modified',
        ),
        baseline: json['baseline'] as String?,
        current: json['current'] as String?,
      );
}

/// Changes to a page's title, canonical URL, and meta tags.
@immutable
final class HeaderDiff {
  /// Whether the page title changed.
  final bool titleChanged;

  /// The page title in the baseline, if available.
  final String? baselineTitle;

  /// The page title in the current build, if available.
  final String? currentTitle;

  /// Whether the canonical URL changed.
  final bool canonicalChanged;

  /// The canonical URL in the baseline, if available.
  final String? baselineCanonical;

  /// The canonical URL in the current build, if available.
  final String? currentCanonical;

  /// The changes to `<meta>` tags, with the same keys as [HeaderMetadata.meta].
  final Map<String, HeaderPropertyDiff> metaChanges;

  /// Creates a set of metadata changes.
  ///
  /// To find the changes between two pages, use [compare] instead.
  const HeaderDiff({
    this.titleChanged = false,
    this.baselineTitle,
    this.currentTitle,
    this.canonicalChanged = false,
    this.baselineCanonical,
    this.currentCanonical,
    this.metaChanges = const {},
  });

  /// Whether the page title, canonical URL, or meta tags changed.
  bool get hasDiff =>
      titleChanged || canonicalChanged || metaChanges.isNotEmpty;

  /// Converts these changes to a JSON-encodable map.
  Map<String, Object?> toJson() => {
    'hasDiff': hasDiff,
    'titleChanged': titleChanged,
    'baselineTitle': ?baselineTitle,
    'currentTitle': ?currentTitle,
    'canonicalChanged': canonicalChanged,
    'baselineCanonical': ?baselineCanonical,
    'currentCanonical': ?currentCanonical,
    'metaChanges': metaChanges.map((k, v) => MapEntry(k, v.toJson())),
  };

  /// Creates a set of changes from [json] in the format produced by [toJson].
  factory HeaderDiff.fromJson(Map<String, Object?> json) => HeaderDiff(
    titleChanged: json['titleChanged'] as bool? ?? false,
    baselineTitle: json['baselineTitle'] as String?,
    currentTitle: json['currentTitle'] as String?,
    canonicalChanged: json['canonicalChanged'] as bool? ?? false,
    baselineCanonical: json['baselineCanonical'] as String?,
    currentCanonical: json['currentCanonical'] as String?,
    metaChanges:
        (json['metaChanges'] as Map<String, Object?>?)?.map(
          (k, v) => MapEntry(
            k,
            HeaderPropertyDiff.fromJson(v as Map<String, Object?>),
          ),
        ) ??
        const {},
  );

  /// Finds the changes from [baseline] to [current].
  ///
  /// Treats `null` as empty metadata.
  static HeaderDiff compare(HeaderMetadata? baseline, HeaderMetadata? current) {
    if (baseline == null && current == null) {
      return const HeaderDiff();
    }

    final bTitle = baseline?.title ?? '';
    final cTitle = current?.title ?? '';
    final titleChanged = bTitle != cTitle;

    final bCanonical = baseline?.canonical;
    final cCanonical = current?.canonical;
    final canonicalChanged = bCanonical != cCanonical;

    final metaChanges = <String, HeaderPropertyDiff>{};
    final allMetaKeys = <String>{
      ...?baseline?.meta.keys,
      ...?current?.meta.keys,
    }.toList()..sort();

    for (final key in allMetaKeys) {
      final bVal = baseline?.meta[key];
      final cVal = current?.meta[key];
      if (bVal == cVal) continue;

      metaChanges[key] = HeaderPropertyDiff(
        type: switch ((bVal, cVal)) {
          (null, _) => .added,
          (_, null) => .removed,
          _ => .modified,
        },
        baseline: bVal,
        current: cVal,
      );
    }

    return HeaderDiff(
      titleChanged: titleChanged,
      baselineTitle: baseline?.title,
      currentTitle: current?.title,
      canonicalChanged: canonicalChanged,
      baselineCanonical: baseline?.canonical,
      currentCanonical: current?.canonical,
      metaChanges: metaChanges,
    );
  }
}
