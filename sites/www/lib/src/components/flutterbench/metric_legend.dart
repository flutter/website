// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/material_symbols.dart';

/// The leaderboard's metric definitions: a section heading
/// and a grid of [MetricDefinition]s.
///
/// Used from Markdown as:
///
/// ```md
/// <MetricLegend title="Metric definitions and formulas">
///
/// <MetricDefinition icon="percent" title="Pass@K (%)">
///
/// Markdown body...
///
/// </MetricDefinition>
///
/// </MetricLegend>
/// ```
class MetricLegend extends StatelessComponent {
  const MetricLegend({required this.title, this.child, super.key});

  /// Creates a [MetricLegend] from Markdown element attributes.
  static MetricLegend fromAttrs(
    Map<String, String> attrs,
    Component? child,
  ) => MetricLegend(title: attrs['title'] ?? '', child: child);

  /// The section heading.
  final String title;

  /// The [MetricDefinition]s to lay out.
  final Component? child;

  @override
  Component build(BuildContext context) => section(
    classes: 'bench-metric-legend',
    [
      if (title.isNotEmpty) h2(classes: 'bench-section-title', [.text(title)]),
      div(classes: 'bench-metric-grid', [?child]),
    ],
  );
}

/// One metric in a [MetricLegend]: an icon tile, a title, and a description.
///
/// The [icon] is a Material Symbols name, resolved on the server,
/// so an unknown name fails the build.
class MetricDefinition extends StatelessComponent {
  const MetricDefinition({
    required this.title,
    this.icon,
    this.child,
    super.key,
  });

  /// Creates a [MetricDefinition] from Markdown element attributes.
  static MetricDefinition fromAttrs(
    Map<String, String> attrs,
    Component? child,
  ) => MetricDefinition(
    title: attrs['title'] ?? '',
    icon: attrs['icon'],
    child: child,
  );

  /// The metric's name, such as `Pass@K (%)`.
  final String title;

  /// The Material Symbols icon name, such as `percent`.
  final String? icon;

  /// The metric's description.
  final Component? child;

  @override
  Component build(BuildContext context) => div(classes: 'bench-metric', [
    if (icon case final icon?)
      span(classes: 'bench-icon-tile', [Icon(MaterialSymbols.byName(icon))]),
    h3(classes: 'bench-metric-title', [.text(title)]),
    div(classes: 'bench-metric-body', [?child]),
  ]);
}
