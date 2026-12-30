// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:math' as math;

import 'diff_entry.dart';
import 'header_metadata.dart';

/// The comparison results for one route across all its viewports.
final class DiffRoute {
  /// The route path, such as `/reference/flutter-cli`.
  final String route;

  /// The comparison results for each viewport, keyed by viewport name.
  final Map<String, DiffEntry> viewports;

  /// Creates a route with the comparison results for its [viewports].
  DiffRoute({
    required this.route,
    required this.viewports,
  });

  /// The entry for [viewport], or the first available entry as a fallback.
  DiffEntry? entryForViewport(String viewport) =>
      viewports[viewport] ?? viewports.values.firstOrNull;

  /// The overall status of this route across viewports.
  ///
  /// A failure takes precedence over a visual change,
  /// followed by an added screenshot, then a removed screenshot.
  DiffStatus get status {
    final statuses = {for (final entry in viewports.values) entry.status};
    const precedence = <DiffStatus>[.failed, .changed, .added, .removed];
    return precedence.where(statuses.contains).firstOrNull ?? .unchanged;
  }

  /// The first available error message across viewports.
  String? get errorMessage =>
      viewports.values.map((e) => e.errorMessage).nonNulls.firstOrNull;

  /// Whether this route has any changes or failures.
  bool get hasDiff => status != .unchanged || hasHeaderDiff;

  /// Whether the page title, canonical URL, or meta tags changed.
  bool get hasHeaderDiff => headerDiff?.hasDiff ?? false;

  /// The first available page metadata for the current build.
  HeaderMetadata? get currentMetadata =>
      viewports.values.map((e) => e.currentMetadata).nonNulls.firstOrNull;

  /// The first available page metadata for the baseline.
  HeaderMetadata? get baselineMetadata =>
      viewports.values.map((e) => e.baselineMetadata).nonNulls.firstOrNull;

  /// The first available metadata comparison for this route.
  HeaderDiff? get headerDiff =>
      viewports.values.map((e) => e.headerDiff).nonNulls.firstOrNull;

  /// The largest percentage of changed pixels across viewports.
  double get maxDiffPercentage =>
      viewports.values.map((e) => e.diffPercentage).fold(0.0, math.max);

  /// Groups [entries] by route, keyed by route path.
  static Map<String, DiffRoute> groupEntries(List<DiffEntry> entries) {
    final map = <String, Map<String, DiffEntry>>{};

    for (final entry in entries) {
      map.putIfAbsent(entry.route, () => {})[entry.viewport] = entry;
    }

    return {
      for (final MapEntry(key: route, value: viewports) in map.entries)
        route: DiffRoute(route: route, viewports: viewports),
    };
  }
}
