// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/material_symbols.dart';

// Card components for Flutter Bench's methodology page.
//
// They take their body content as Markdown children,
// so the copy stays in the page's Markdown file.
// Icon names are resolved on the server with `MaterialSymbols.byName`,
// so an unknown name fails the build.
//
// Note: jaspr_content matches custom component names by prefix,
// so wrapper and card names intentionally don't share a prefix.

/// A responsive grid of [DimensionCard]s, optionally preceded by a proportional
/// weight bar parsed from `weights="Outcome:65:outcome,Quality:35:quality"`.
///
/// Used from Markdown as `<ScoreDimensions>...</ScoreDimensions>`.
class ScoreDimensions extends StatelessComponent {
  const ScoreDimensions({this.weights = const [], this.child, super.key});

  /// Creates a [ScoreDimensions] from Markdown element attributes.
  static ScoreDimensions fromAttrs(
    Map<String, String> attrs,
    Component? child,
  ) => ScoreDimensions(
    weights: _parseWeights(attrs['weights']),
    child: child,
  );

  /// Optional weighted segments shown as a stacked proportion bar.
  final List<({String label, int percent, String category})> weights;

  /// The [DimensionCard]s to lay out.
  final Component? child;

  static List<({String label, int percent, String category})> _parseWeights(
    String? raw,
  ) {
    if (raw == null || raw.trim().isEmpty) return const [];
    final result = <({String label, int percent, String category})>[];
    for (final entry in raw.split(',')) {
      final parts = entry.split(':');
      if (parts.length >= 2) {
        final percent = int.tryParse(parts[1].trim());
        if (percent != null && percent > 0) {
          result.add((
            label: parts[0].trim(),
            percent: percent,
            category: parts.length >= 3 ? parts[2].trim() : 'outcome',
          ));
        }
      }
    }
    return result;
  }

  @override
  Component build(BuildContext context) =>
      div(classes: 'dimension-cards-grid', [
        if (weights.isNotEmpty)
          div(
            classes: 'score-weight-bar',
            attributes: {
              'role': 'img',
              'aria-label': [
                for (final w in weights) '${w.label} ${w.percent}%',
              ].join(', '),
            },
            [
              for (final w in weights)
                div(
                  classes: 'weight-segment ${w.category}',
                  styles: Styles(flex: Flex(grow: w.percent.toDouble())),
                  [
                    span(classes: 'weight-label', [
                      .text('${w.label} · ${w.percent}%'),
                    ]),
                  ],
                ),
            ],
          ),
        ?child,
      ]);
}

/// A card describing one scoring dimension, such as Outcome or Quality.
///
/// Used from Markdown as:
///
/// ```md
/// <DimensionCard title="1. Outcome" icon="check_circle"
///     category="outcome" badge="65% weight">
///
/// Markdown body...
///
/// </DimensionCard>
/// ```
///
/// The [category] (`outcome`, `quality`, or `accent`) sets the accent color.
class DimensionCard extends StatelessComponent {
  const DimensionCard({
    required this.title,
    this.icon,
    this.category,
    this.footer,
    this.badge,
    this.child,
    super.key,
  });

  /// Creates a [DimensionCard] from Markdown element attributes.
  static DimensionCard fromAttrs(
    Map<String, String> attrs,
    Component? child,
  ) => DimensionCard(
    title: attrs['title'] ?? '',
    icon: attrs['icon'],
    category: attrs['category'],
    footer: attrs['footer'],
    badge: attrs['badge'],
    child: child,
  );

  /// The card heading.
  final String title;

  /// The Material Symbols icon name, such as `check_circle`.
  final String? icon;

  /// The accent color category: `outcome`, `quality`, or `accent`.
  final String? category;

  /// Optional text shown below the card body.
  final String? footer;

  /// Optional badge shown at the end of the header row.
  final String? badge;

  /// The card body.
  final Component? child;

  @override
  Component build(BuildContext context) {
    final categoryClass = category ?? '';
    return div(classes: 'dimension-card $categoryClass'.trim(), [
      div(classes: 'card-header-row', [
        if (icon case final icon?)
          div(classes: 'card-icon-wrap $categoryClass', [
            Icon(MaterialSymbols.byName(icon)),
          ]),
        h4([.text(title)]),
      ]),
      div(classes: 'card-body', [?child]),
      if (footer != null || badge != null)
        div(classes: 'card-footer-info', [
          if (footer case final footer?) span([.text(footer)]),
          if (badge case final badge?)
            span(classes: 'badge $categoryClass', [.text(badge)]),
        ]),
    ]);
  }
}

/// A 2×2 grid of [AuditOutcome] cards describing how human reviewers
/// classify initial trial runs during task audits.
///
/// Used from Markdown as `<AuditGrid>...</AuditGrid>`.
class AuditGrid extends StatelessComponent {
  const AuditGrid({this.child, super.key});

  /// Creates an [AuditGrid] from Markdown element attributes.
  static AuditGrid fromAttrs(
    Map<String, String> attrs,
    Component? child,
  ) => AuditGrid(child: child);

  /// The [AuditOutcome] cards to lay out.
  final Component? child;

  @override
  Component build(BuildContext context) => div(classes: 'audit-grid', [?child]);
}

/// A single classification card inside an [AuditGrid].
///
/// Used from Markdown as:
///
/// ```md
/// <AuditOutcome title="Working as intended (Pass)" icon="check_circle"
///     status="pass" badge="Accurate">
///
/// Markdown body...
///
/// </AuditOutcome>
/// ```
///
/// The [status] (`pass`, `fail`, `false-positive`, or `false-negative`)
/// sets the card's accent color.
class AuditOutcome extends StatelessComponent {
  const AuditOutcome({
    required this.title,
    this.icon,
    this.status,
    this.badge,
    this.child,
    super.key,
  });

  /// Creates an [AuditOutcome] from Markdown element attributes.
  static AuditOutcome fromAttrs(
    Map<String, String> attrs,
    Component? child,
  ) => AuditOutcome(
    title: attrs['title'] ?? '',
    icon: attrs['icon'],
    status: attrs['status'],
    badge: attrs['badge'],
    child: child,
  );

  /// The card heading.
  final String title;

  /// The Material Symbols icon name, such as `check_circle`.
  final String? icon;

  /// The accent color: `pass`, `fail`, `false-positive`, or `false-negative`.
  final String? status;

  /// Optional status pill shown at the end of the header row.
  final String? badge;

  /// The card body.
  final Component? child;

  @override
  Component build(BuildContext context) {
    final statusClass = status ?? '';
    return div(classes: 'audit-outcome $statusClass'.trim(), [
      div(classes: 'audit-outcome-header', [
        if (icon case final icon?)
          span(classes: 'audit-icon-wrap', [
            Icon(MaterialSymbols.byName(icon), size: '20px'),
          ]),
        h4([.text(title)]),
        if (badge case final badge?)
          span(classes: 'audit-badge', [.text(badge)]),
      ]),
      div(classes: 'card-body', [?child]),
    ]);
  }
}

/// A vertical scale showing how Result Scores map from `1.00`
/// down to `0.00` across a set of [ScaleBand]s.
///
/// Used from Markdown as `<ResultScale>...</ResultScale>`.
class ResultScale extends StatelessComponent {
  const ResultScale({this.child, super.key});

  /// Creates a [ResultScale] from Markdown element attributes.
  static ResultScale fromAttrs(
    Map<String, String> attrs,
    Component? child,
  ) => ResultScale(child: child);

  /// The [ScaleBand] rows, in descending score order.
  final Component? child;

  @override
  Component build(BuildContext context) =>
      div(classes: 'result-scale-card', [?child]);
}

/// One band inside a [ResultScale], pairing an optional score anchor
/// (such as `1.00` or `0.00`) with a label and description.
///
/// Used from Markdown as:
///
/// ```md
/// <ScaleBand title="Perfect success" score="1.00" level="perfect">
///
/// Markdown body...
///
/// </ScaleBand>
/// ```
class ScaleBand extends StatelessComponent {
  const ScaleBand({
    required this.title,
    this.score,
    this.level,
    this.child,
    super.key,
  });

  /// Creates a [ScaleBand] from Markdown element attributes.
  static ScaleBand fromAttrs(
    Map<String, String> attrs,
    Component? child,
  ) => ScaleBand(
    title: attrs['title'] ?? '',
    score: attrs['score'],
    level: attrs['level'],
    child: child,
  );

  /// The band heading.
  final String title;

  /// Optional exact score anchor, such as `'1.00'` or `'0.00'`.
  final String? score;

  /// The band's color along the scale:
  /// `perfect`, `minor`, `partial`, `poor`, or `failure`.
  final String? level;

  /// The band description.
  final Component? child;

  @override
  Component build(BuildContext context) {
    final levelClass = level ?? '';
    return div(classes: 'scale-band $levelClass'.trim(), [
      div(classes: 'scale-score-col', [
        if (score case final score? when score.isNotEmpty)
          span(classes: 'scale-score-pill', [.text(score)])
        else
          const span(
            classes: 'scale-score-dot',
            attributes: {'aria-hidden': 'true'},
            [],
          ),
      ]),
      div(classes: 'scale-band-content', [
        h4([.text(title)]),
        div(classes: 'card-body', [?child]),
      ]),
    ]);
  }
}
