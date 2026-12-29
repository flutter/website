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

  /// The number of entries, including missing screenshots and failed captures.
  final int totalCount;

  /// The number of screenshots with visual changes.
  final int changedCount;

  /// The number of entries with changes to the page metadata.
  ///
  /// This count includes entries with unchanged screenshots.
  final int metadataChangedCount;

  /// The number of screenshots added.
  final int addedCount;

  /// The number of screenshots removed.
  final int removedCount;

  /// The number of failed captures.
  final int failedCount;

  /// The number of screenshots classified as visually unchanged.
  final int unchangedCount;

  /// The results for each route and viewport.
  final List<DiffEntry> entries;

  /// Whether the report contains any changes or failed captures.
  bool get hasDiff =>
      changedCount > 0 ||
      addedCount > 0 ||
      removedCount > 0 ||
      failedCount > 0 ||
      metadataChangedCount > 0;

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
        case DiffStatus.changed:
          changed++;
        case DiffStatus.added:
          added++;
        case DiffStatus.removed:
          removed++;
        case DiffStatus.failed:
          failed++;
        case DiffStatus.unchanged:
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

  Map<String, dynamic> toJson() => {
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
    'entries': entries.map((e) => e.toJson()).toList(),
  };

  factory DiffManifest.fromJson(Map<String, dynamic> json) => DiffManifest(
    site: json['site'] as String? ?? 'docs',
    timestamp: json['timestamp'] != null
        ? DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now()
        : DateTime.now(),
    baseRef: json['baseRef'] as String? ?? 'main',
    totalCount: json['totalCount'] as int? ?? 0,
    changedCount: json['changedCount'] as int? ?? 0,
    metadataChangedCount: json['metadataChangedCount'] as int? ?? 0,
    addedCount: json['addedCount'] as int? ?? 0,
    removedCount: json['removedCount'] as int? ?? 0,
    failedCount: json['failedCount'] as int? ?? 0,
    unchangedCount: json['unchangedCount'] as int? ?? 0,
    entries:
        (json['entries'] as List<dynamic>?)
            ?.map((e) => DiffEntry.fromJson(e as Map<String, dynamic>))
            .toList() ??
        const [],
  );

  /// Saves this manifest as JSON to [file].
  void saveToFile(File file) {
    if (!file.parent.existsSync()) {
      file.parent.createSync(recursive: true);
    }
    const encoder = JsonEncoder.withIndent('  ');
    file.writeAsStringSync(encoder.convert(toJson()));
  }

  /// Loads a [DiffManifest] from [file].
  static DiffManifest loadFromFile(File file) {
    final contents = file.readAsStringSync();
    final json = jsonDecode(contents) as Map<String, dynamic>;
    return DiffManifest.fromJson(json);
  }
}
