// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:glob/glob.dart';
import 'package:path/path.dart' as path;
import 'package:yaml/yaml.dart';

/// The order in which to sample matching route paths.
enum RouteSortOrder {
  ascending,
  descending,
  none;

  static RouteSortOrder fromString(String? value) {
    return switch (value?.toLowerCase().trim()) {
      'asc' || 'ascending' => RouteSortOrder.ascending,
      'desc' || 'descending' => RouteSortOrder.descending,
      _ => RouteSortOrder.none,
    };
  }
}

/// A rule that applies to a set of routes matching a glob pattern.
final class RouteRule {
  /// The glob pattern, such as `/blog/*` or `/cookbook/**`.
  final String pattern;

  /// The compiled [pattern] for matching routes.
  final Glob glob;

  /// The sample size, or `null` to keep all matches.
  final int? limit;

  /// The order of the matches before applying [limit].
  final RouteSortOrder sort;

  RouteRule({
    required this.pattern,
    this.limit,
    this.sort = RouteSortOrder.none,
  }) : glob = Glob(pattern);

  factory RouteRule.fromYaml(YamlMap map) {
    final pattern = map['pattern']?.toString() ?? '';
    final limit = map['limit'] is int
        ? map['limit'] as int
        : int.tryParse(map['limit']?.toString() ?? '');
    final sort = RouteSortOrder.fromString(map['sort']?.toString());

    return RouteRule(
      pattern: pattern,
      limit: limit,
      sort: sort,
    );
  }
}

/// Rules for selecting which routes to capture.
final class VisualDiffConfig {
  /// The sampling rules to apply to matching paths.
  final List<RouteRule> routeRules;

  /// Glob patterns for routes to exclude.
  final List<Glob> excludeGlobs;

  /// Paths that bypass sampling limits and exclusions.
  final Set<String> includeRoutes;

  const VisualDiffConfig({
    this.routeRules = const [],
    this.excludeGlobs = const [],
    this.includeRoutes = const {},
  });

  /// Searches [searchDirectory] and its ancestors for a configuration file.
  ///
  /// In each directory, checks `visual_diff.yaml` before `.visual_diff.yaml`.
  static VisualDiffConfig? findConfig(Directory searchDirectory) {
    var current = searchDirectory.absolute;
    while (true) {
      final file = File(path.join(current.path, 'visual_diff.yaml'));
      if (file.existsSync()) {
        return loadFromFile(file);
      }
      final dotFile = File(path.join(current.path, '.visual_diff.yaml'));
      if (dotFile.existsSync()) {
        return loadFromFile(dotFile);
      }
      final parent = current.parent;
      if (parent.path == current.path) break;
      current = parent;
    }
    return null;
  }

  /// Reads [file] or returns `null` if the file is missing or invalid.
  static VisualDiffConfig? loadFromFile(File file) {
    if (!file.existsSync()) return null;
    try {
      final yaml = loadYaml(file.readAsStringSync());
      if (yaml is! YamlMap) return null;
      return VisualDiffConfig.fromYaml(yaml);
    } catch (_) {
      return null;
    }
  }

  /// Parses configuration from a YAML map.
  factory VisualDiffConfig.fromYaml(YamlMap yaml) {
    final rules = <RouteRule>[];
    if (yaml['routes'] case final YamlList list) {
      for (final item in list) {
        if (item is YamlMap) {
          rules.add(RouteRule.fromYaml(item));
        }
      }
    }

    final excludeGlobs = <Glob>[];
    if (yaml['exclude'] case final YamlList list) {
      for (final item in list) {
        if (item != null) {
          excludeGlobs.add(Glob(item.toString()));
        }
      }
    }

    final includeRoutes = <String>{};
    if (yaml['include'] case final YamlList list) {
      for (final item in list) {
        if (item != null) {
          includeRoutes.add(_normalizeRoute(item.toString()));
        }
      }
    }

    return VisualDiffConfig(
      routeRules: rules,
      excludeGlobs: excludeGlobs,
      includeRoutes: includeRoutes,
    );
  }

  /// Selects routes from [allRoutes] and sorts them by path.
  ///
  /// Paths in [changedHtmlRoutes] or [includeRoutes] bypass exclusions
  /// and sampling limits.
  /// Setting [disableLimits] skips sampling but still applies exclusions.
  List<String> filterRoutes({
    required Iterable<String> allRoutes,
    Set<String> changedHtmlRoutes = const {},
    bool disableLimits = false,
  }) {
    final normalizedAll = allRoutes.map(_normalizeRoute).toSet();
    final normalizedChanged = changedHtmlRoutes.map(_normalizeRoute).toSet();
    final normalizedInclude = includeRoutes.map(_normalizeRoute).toSet();

    final candidateRoutes = <String>{};
    for (final r in normalizedAll) {
      if (normalizedChanged.contains(r) || normalizedInclude.contains(r)) {
        candidateRoutes.add(r);
        continue;
      }
      var isExcluded = false;
      for (final glob in excludeGlobs) {
        if (glob.matches(r)) {
          isExcluded = true;
          break;
        }
      }
      if (!isExcluded) {
        candidateRoutes.add(r);
      }
    }

    if (disableLimits) {
      return candidateRoutes.toList()..sort();
    }

    final remainingRoutes = Set<String>.from(candidateRoutes);
    final retainedRoutes = <String>{};

    for (final rule in routeRules) {
      final matches = candidateRoutes.where(rule.glob.matches).toList();
      if (matches.isEmpty) continue;

      // Track unmatched paths separately because rules can overlap.
      remainingRoutes.removeAll(matches);

      if (rule.limit == null ||
          rule.limit! <= 0 ||
          matches.length <= rule.limit!) {
        retainedRoutes.addAll(matches);
        continue;
      }

      switch (rule.sort) {
        case RouteSortOrder.ascending:
          matches.sort();
        case RouteSortOrder.descending:
          matches.sort((a, b) => b.compareTo(a));
        case RouteSortOrder.none:
          break;
      }

      final sampled = matches.sublist(0, rule.limit!);
      retainedRoutes.addAll(sampled);

      // Keep changed and explicitly included paths outside the sample.
      for (final r in matches.sublist(rule.limit!)) {
        if (normalizedChanged.contains(r) || normalizedInclude.contains(r)) {
          retainedRoutes.add(r);
        }
      }
    }

    // Sampling limits apply only to matching paths.
    retainedRoutes.addAll(remainingRoutes);

    for (final r in normalizedChanged) {
      if (normalizedAll.contains(r)) {
        retainedRoutes.add(r);
      }
    }
    for (final r in normalizedInclude) {
      if (normalizedAll.contains(r)) {
        retainedRoutes.add(r);
      }
    }

    return retainedRoutes.toList()..sort();
  }

  static String _normalizeRoute(String rawRoute) {
    var route = rawRoute.trim();
    if (!route.startsWith('/')) {
      route = '/$route';
    }
    if (route.length > 1 && route.endsWith('/')) {
      route = route.substring(0, route.length - 1);
    }
    return route;
  }
}
