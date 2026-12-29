// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'diff_entry.dart';
import 'header_metadata.dart';

/// The comparison results for one route across all its viewports.
final class DiffRoute {
  final String route;
  final Map<String, DiffEntry> viewports;

  DiffRoute({
    required this.route,
    required this.viewports,
  });

  /// The entry for [viewport] or the first available entry as a fallback.
  DiffEntry? entryForViewport(String viewport) {
    if (viewports.containsKey(viewport)) {
      return viewports[viewport];
    }
    return viewports.isNotEmpty ? viewports.values.first : null;
  }

  /// The overall status of this route across viewports.
  ///
  /// A failed capture takes precedence over a visual change,
  /// followed by an added screenshot, then a removed screenshot.
  DiffStatus get status {
    if (viewports.values.any((e) => e.status == DiffStatus.failed)) {
      return DiffStatus.failed;
    }
    if (viewports.values.any((e) => e.status == DiffStatus.changed)) {
      return DiffStatus.changed;
    }
    if (viewports.values.any((e) => e.status == DiffStatus.added)) {
      return DiffStatus.added;
    }
    if (viewports.values.any((e) => e.status == DiffStatus.removed)) {
      return DiffStatus.removed;
    }
    return DiffStatus.unchanged;
  }

  /// The first captured error message across viewports, if any.
  String? get errorMessage {
    for (final e in viewports.values) {
      if (e.errorMessage != null) return e.errorMessage;
    }
    return null;
  }

  /// Whether this route has any changes or failed captures.
  bool get hasDiff => status != DiffStatus.unchanged || hasHeaderDiff;

  /// Whether the page title, canonical URL, or meta tags changed.
  bool get hasHeaderDiff => headerDiff?.hasDiff ?? false;

  /// The first available page metadata for the current build.
  HeaderMetadata? get currentMetadata {
    for (final e in viewports.values) {
      if (e.currentMetadata != null) return e.currentMetadata;
    }
    return null;
  }

  /// The first available page metadata for the baseline.
  HeaderMetadata? get baselineMetadata {
    for (final e in viewports.values) {
      if (e.baselineMetadata != null) return e.baselineMetadata;
    }
    return null;
  }

  /// The first available metadata comparison for this route.
  HeaderDiff? get headerDiff {
    for (final e in viewports.values) {
      if (e.headerDiff != null) return e.headerDiff;
    }
    return null;
  }

  /// The largest percentage of changed pixels across viewports.
  double get maxDiffPercentage {
    var max = 0.0;
    for (final e in viewports.values) {
      if (e.diffPercentage > max) max = e.diffPercentage;
    }
    return max;
  }

  /// The number of changed pixels across all viewports.
  int get totalDiffPixels {
    var sum = 0;
    for (final e in viewports.values) {
      sum += e.diffPixels;
    }
    return sum;
  }

  /// Groups [entries] by route and viewport.
  static Map<String, DiffRoute> groupEntries(List<DiffEntry> entries) {
    final map = <String, Map<String, DiffEntry>>{};

    for (final entry in entries) {
      map.putIfAbsent(entry.route, () => {})[entry.viewport] = entry;
    }

    final routes = <String, DiffRoute>{};
    for (final entry in map.entries) {
      routes[entry.key] = DiffRoute(
        route: entry.key,
        viewports: entry.value,
      );
    }

    return routes;
  }
}
