// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:meta/meta.dart';

import 'diff_entry.dart';

/// A report of screenshot and metadata comparisons for one site.
@immutable
final class DiffManifest {
  /// The site identifier, such as `docs` or `www`.
  final String site;

  /// When the comparison finished.
  final DateTime timestamp;

  /// The baseline identifier, such as a Git ref.
  final String baseRef;

  /// The total number of entries, regardless of status.
  final int totalCount;

  /// The number of screenshots with visual changes.
  final int changedCount;

  /// The number of entries with changes to the page metadata.
  ///
  /// This count includes entries with unchanged screenshots.
  final int metadataChangedCount;

  /// The number of added screenshots.
  final int addedCount;

  /// The number of removed screenshots.
  final int removedCount;

  /// The number of screenshots that couldn't be captured or decoded.
  final int failedCount;

  /// The number of screenshots classified as visually unchanged.
  final int unchangedCount;

  /// The results for each route and viewport.
  final List<DiffEntry> entries;

  /// Whether the report contains any changes or failures.
  bool get hasDiff =>
      changedCount > 0 ||
      addedCount > 0 ||
      removedCount > 0 ||
      failedCount > 0 ||
      metadataChangedCount > 0;

  /// Creates a manifest with the specified entries and precomputed counts.
  ///
  /// To calculate the counts, use [DiffManifest.fromEntries] instead.
  const DiffManifest({
    required this.site,
    required this.timestamp,
    required this.baseRef,
    required this.totalCount,
    required this.changedCount,
    this.metadataChangedCount = 0,
    required this.addedCount,
    required this.removedCount,
    this.failedCount = 0,
    required this.unchangedCount,
    required this.entries,
  });

  /// Creates a manifest and counts its [entries] by status.
  ///
  /// If [timestamp] is omitted, uses the current time.
  factory DiffManifest.fromEntries({
    required String site,
    required String baseRef,
    required List<DiffEntry> entries,
    DateTime? timestamp,
  }) {
    var changed = 0;
    var metadataChanged = 0;
    var added = 0;
    var removed = 0;
    var failed = 0;
    var unchanged = 0;

    for (final entry in entries) {
      if (entry.hasHeaderDiff) {
        metadataChanged++;
      }
      switch (entry.status) {
        case .changed:
          changed++;
        case .added:
          added++;
        case .removed:
          removed++;
        case .failed:
          failed++;
        case .unchanged:
          unchanged++;
      }
    }

    return DiffManifest(
      site: site,
      timestamp: timestamp ?? DateTime.now(),
      baseRef: baseRef,
      totalCount: entries.length,
      changedCount: changed,
      metadataChangedCount: metadataChanged,
      addedCount: added,
      removedCount: removed,
      failedCount: failed,
      unchangedCount: unchanged,
      entries: entries,
    );
  }

  /// Converts this manifest to a JSON-encodable map.
  Map<String, Object?> toJson() => {
    'site': site,
    'timestamp': timestamp.toIso8601String(),
    'baseRef': baseRef,
    'totalCount': totalCount,
    'changedCount': changedCount,
    'metadataChangedCount': metadataChangedCount,
    'addedCount': addedCount,
    'removedCount': removedCount,
    'failedCount': failedCount,
    'unchangedCount': unchangedCount,
    'entries': [for (final entry in entries) entry.toJson()],
  };

  /// Creates a manifest from [json] in the format produced by [toJson].
  factory DiffManifest.fromJson(Map<String, Object?> json) => DiffManifest(
    site: json['site'] as String? ?? 'docs',
    timestamp:
        DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
    baseRef: json['baseRef'] as String? ?? 'main',
    totalCount: json['totalCount'] as int? ?? 0,
    changedCount: json['changedCount'] as int? ?? 0,
    metadataChangedCount: json['metadataChangedCount'] as int? ?? 0,
    addedCount: json['addedCount'] as int? ?? 0,
    removedCount: json['removedCount'] as int? ?? 0,
    failedCount: json['failedCount'] as int? ?? 0,
    unchangedCount: json['unchangedCount'] as int? ?? 0,
    entries: [
      for (final entry in json['entries'] as List<Object?>? ?? const [])
        DiffEntry.fromJson(entry as Map<String, Object?>),
    ],
  );

  /// Saves this manifest as JSON to [file].
  void saveToFile(File file) {
    file.parent.createSync(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    file.writeAsStringSync(encoder.convert(toJson()));
  }

  /// Loads a manifest from the JSON in [file].
  static DiffManifest loadFromFile(File file) {
    final contents = file.readAsStringSync();
    final json = jsonDecode(contents) as Map<String, Object?>;
    return DiffManifest.fromJson(json);
  }
}
