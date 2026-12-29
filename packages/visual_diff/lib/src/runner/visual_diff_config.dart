// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:glob/glob.dart';
import 'package:yaml/yaml.dart';

import '../routes.dart';

/// The order in which to sample matching route paths.
enum RouteSortOrder {
  /// Alphabetical order.
  ascending,

  /// Reverse alphabetical order.
  descending,

  /// The original order of the routes.
  none;

  /// The order named [value], such as `asc` or `descending`,
  /// or [none] if the name is missing or unknown.
  static RouteSortOrder fromString(String? value) {
    return switch (value?.toLowerCase().trim()) {
      'asc' || 'ascending' => .ascending,
      'desc' || 'descending' => .descending,
      _ => .none,
    };
  }
}

/// A sampling rule for routes that match a glob pattern.
final class RouteRule {
  /// The glob pattern, such as `/blog/*` or `/cookbook/**`.
  final String pattern;

  /// The compiled [pattern] for matching routes.
  final Glob glob;

  /// The sample size, or `null` to keep all matches.
  final int? limit;

  /// The order of the matches before applying [limit].
  final RouteSortOrder sort;

  /// Creates a rule for routes that match [pattern].
  RouteRule({
    required this.pattern,
    this.limit,
    this.sort = .none,
  }) : glob = Glob(pattern);

  /// Whether this rule samples its matches instead of keeping them all.
  bool get hasLimit => (limit ?? 0) > 0;

  /// Creates a rule from an item in the `routes` list of a configuration file.
  factory RouteRule.fromYaml(YamlMap map) {
    final pattern = map['pattern']?.toString() ?? '';
    final limit = switch (map['limit']) {
      final int limit => limit,
      final value => int.tryParse('$value'),
    };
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

  /// Creates a configuration with the specified rules.
  const VisualDiffConfig({
    this.routeRules = const [],
    this.excludeGlobs = const [],
    this.includeRoutes = const {},
  });

  /// Loads a configuration from [file],
  /// or returns `null` if it's missing or empty.
  ///
  /// Throws a [FormatException] if the file isn't a valid configuration.
  static VisualDiffConfig? loadFromFile(File file) {
    if (!file.existsSync()) return null;
    return switch (loadYaml(file.readAsStringSync(), sourceUrl: file.uri)) {
      null => null,
      final YamlMap yaml => VisualDiffConfig.fromYaml(yaml),
      _ => throw FormatException('Expected a YAML map in ${file.path}.'),
    };
  }

  /// Creates a configuration from the parsed contents of a YAML file.
  factory VisualDiffConfig.fromYaml(YamlMap yaml) {
    return VisualDiffConfig(
      routeRules: [
        if (yaml['routes'] case final YamlList list)
          for (final item in list)
            if (item is YamlMap) RouteRule.fromYaml(item),
      ],
      excludeGlobs: [
        if (yaml['exclude'] case final YamlList list)
          for (final item in list.nonNulls) Glob(item.toString()),
      ],
      includeRoutes: {
        if (yaml['include'] case final YamlList list)
          for (final item in list.nonNulls) normalizeRoute(item.toString()),
      },
    );
  }

  /// Whether a sampling limit can leave out [route].
  bool isSampled(String route) =>
      !includeRoutes.contains(route) &&
      routeRules.any((rule) => rule.hasLimit && rule.glob.matches(route));

  /// Selects routes from [allRoutes] and sorts them by path.
  ///
  /// Paths in [includeRoutes] bypass exclusions and sampling limits.
  /// Setting [disableLimits] skips sampling but still applies exclusions.
  List<String> filterRoutes({
    required Iterable<String> allRoutes,
    bool disableLimits = false,
  }) {
    final normalizedAll = allRoutes.map(normalizeRoute).toSet();
    final normalizedInclude = includeRoutes.map(normalizeRoute).toSet();

    final candidateRoutes = {
      for (final r in normalizedAll)
        if (normalizedInclude.contains(r) ||
            !excludeGlobs.any((glob) => glob.matches(r)))
          r,
    };

    if (disableLimits) {
      return candidateRoutes.toList()..sort();
    }

    final remainingRoutes = {...candidateRoutes};
    final retainedRoutes = <String>{};

    for (final rule in routeRules) {
      final matches = candidateRoutes.where(rule.glob.matches).toList();
      if (matches.isEmpty) continue;

      // Track unmatched paths separately because rules can overlap.
      remainingRoutes.removeAll(matches);

      final limit = rule.limit;
      if (limit == null || limit <= 0 || matches.length <= limit) {
        retainedRoutes.addAll(matches);
        continue;
      }

      switch (rule.sort) {
        case .ascending:
          matches.sort();
        case .descending:
          matches.sort((a, b) => b.compareTo(a));
        case .none:
          break;
      }

      retainedRoutes.addAll(matches.take(limit));
    }

    // Sampling limits apply only to matching paths.
    retainedRoutes.addAll(remainingRoutes);

    // Keep explicitly included paths outside the samples.
    retainedRoutes.addAll(normalizedInclude.intersection(normalizedAll));

    return retainedRoutes.toList()..sort();
  }
}
