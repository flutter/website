// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/material_symbols.dart';
import 'package:universal_web/web.dart' as web;

import '../../models/content/flutter_bench.dart';
import '../../utils/bench_format.dart';

/// The leaderboard columns that can be sorted.
enum SortColumn { agentModel, avgScore, passRate, passAtK, tokens, cost }

/// The leaderboard table, with sortable headers
/// and right-aligned, formatted numbers.
///
/// Shows the baseline metrics of each agent and model pairing.
/// Selecting a row calls [onRowSelected], which opens its details.
///
/// On wide screens, the whole row is the click target.
/// On narrow screens, where the table scrolls sideways, rows aren't
/// tappable, so a scroll gesture can't open the drawer by accident.
/// Instead, a sticky first column keeps each row identifiable,
/// and a last "More details" column has a button for each row.
class BenchTable extends StatelessComponent {
  const BenchTable({
    required this.entries,
    required this.snapshot,
    required this.sortColumn,
    required this.sortAscending,
    required this.onSort,
    required this.onRowSelected,
    this.providerLogos = const {},
    this.selectedEntry,
    super.key,
  });

  /// The rows to show, already sorted.
  final List<BenchComparisonEntry> entries;

  /// Snapshot metadata, used for the scoring weights.
  final BenchSnapshot snapshot;

  /// The column [entries] are sorted by.
  final SortColumn sortColumn;

  /// Whether [entries] are sorted in ascending order.
  final bool sortAscending;

  /// Called when the user selects a column header to sort by.
  final ValueChanged<SortColumn> onSort;

  /// Called when the user selects a row to see its details.
  final ValueChanged<BenchComparisonEntry> onRowSelected;

  /// Logo image URLs keyed by lowercase model provider, such as `google`.
  /// Rows whose provider has no logo show none.
  final Map<String, String> providerLogos;

  /// The entry shown in the detail drawer, whose row is highlighted.
  final BenchComparisonEntry? selectedEntry;

  @override
  Component build(BuildContext context) {
    final scoring = snapshot.scoring;

    return div(classes: 'bench-table-section', [
      // Only shown on narrow screens, where the table scrolls sideways.
      const p(classes: 'bench-swipe-hint', [
        .text('Swipe to see more metrics'),
        Icon(MaterialSymbols.arrow_forward, size: '18px'),
      ]),
      div(classes: 'bench-table-card', [
        div(classes: 'bench-table-scroll', [
          table(classes: 'bench-table', [
            thead([
              tr([
                _buildHeader(
                  label: 'Agent / Model',
                  column: SortColumn.agentModel,
                  isNum: false,
                  tooltip:
                      'The coding agent and model evaluated, '
                      "with the model's reasoning effort level.",
                ),
                _buildHeader(
                  label: 'Pass@K (%)',
                  column: SortColumn.passAtK,
                  isNum: true,
                  tooltip:
                      'Percentage of tasks where at least one trial passed '
                      '(Outcome = 1.0).',
                ),
                _buildHeader(
                  label: 'Pass^K (%)',
                  column: SortColumn.passRate,
                  isNum: true,
                  tooltip:
                      'Percentage of tasks where every trial passed '
                      '(Outcome = 1.0). Measures consistency.',
                ),
                _buildHeader(
                  label: 'Avg Result Score (%)',
                  column: SortColumn.avgScore,
                  isNum: true,
                  tooltip:
                      'Mean Result Score across tasks: '
                      'Outcome (${scoring.outcomePercent}%) + '
                      'Quality (${scoring.qualityPercent}%), '
                      'shown with standard deviation (± SD).',
                ),
                _buildHeader(
                  label: 'Avg Total Tokens',
                  column: SortColumn.tokens,
                  isNum: true,
                  tooltip:
                      'Average token usage to run the full benchmark once: '
                      "the sum of each task's mean tokens across trials.",
                ),
                _buildHeader(
                  label: 'Avg Total Cost',
                  column: SortColumn.cost,
                  isNum: true,
                  tooltip:
                      'Average cost in USD to run the full benchmark once: '
                      "the sum of each task's mean cost across trials.",
                ),
                const th(
                  classes: 'view-more-col',
                  attributes: {'scope': 'col'},
                  [.text('More details')],
                ),
              ]),
            ]),
            tbody([
              for (final entry in entries)
                tr(
                  classes: [
                    'bench-row',
                    if (entry.displayKey == selectedEntry?.displayKey)
                      'selected',
                  ].join(' '),
                  // On wide screens, the whole row is the click target.
                  // The button in the first cell provides keyboard and screen
                  // reader access; its click bubbles up to this handler.
                  events: events(
                    onClick: () {
                      if (_isWideScreen) onRowSelected(entry);
                    },
                  ),
                  [
                    td(classes: 'agent-model-cell', [
                      // Shown on wide screens.
                      button(
                        classes: 'row-details-button',
                        type: .button,
                        attributes: {
                          'aria-haspopup': 'dialog',
                          'aria-label': 'Show details for ${entry.displayKey}',
                        },
                        _agentModel(entry),
                      ),
                      // Shown on narrow screens, where the last column's
                      // button opens the details instead.
                      span(classes: 'agent-model-static', _agentModel(entry)),
                    ]),
                    _metricCell(
                      formatPercent(entry.baselineMetrics?.passAtKRate),
                    ),
                    _metricCell(formatPercent(entry.baselineMetrics?.passRate)),
                    _metricCell(
                      formatScoreWithSd(
                        entry.baselineMetrics?.avgScore,
                        entry.baselineMetrics?.scoreSd,
                      ),
                    ),
                    _metricCell(
                      formatTokens(entry.baselineMetrics?.totalTokens),
                    ),
                    _metricCell(formatCost(entry.baselineMetrics?.totalCost)),
                    td(classes: 'view-more-col', [
                      button(
                        classes: 'view-more-button',
                        type: .button,
                        attributes: {
                          'aria-haspopup': 'dialog',
                          'aria-label': 'Show details for ${entry.displayKey}',
                        },
                        onClick: () => onRowSelected(entry),
                        const [
                          .text('View more'),
                          Icon(MaterialSymbols.right_panel_open, size: '18px'),
                        ],
                      ),
                    ]),
                  ],
                ),
            ]),
          ]),
        ]),
        p(classes: 'bench-table-footnote', [
          .text(
            'K = ${snapshot.trialsPerTask} for this dataset: '
            'each task runs ${snapshot.trialsPerTask} independent trials.',
          ),
        ]),
      ]),
      // Shows the horizontal scroll position on narrow screens,
      // in browsers that support scroll-driven animations.
      const div(
        classes: 'bench-scroll-indicator',
        attributes: {'aria-hidden': 'true'},
        [span(classes: 'bench-scroll-thumb', [])],
      ),
    ]);
  }

  /// Builds a sortable column header with a [tooltip]
  /// that appears when the header is hovered or its button has focus.
  ///
  /// The tooltip is linked to the sort button with `aria-describedby`,
  /// so each header stays a single tab stop.
  Component _buildHeader({
    required String label,
    required SortColumn column,
    required bool isNum,
    required String tooltip,
  }) {
    final isSelected = sortColumn == column;
    final tooltipId = 'bench-th-tooltip-${column.name}';

    return th(
      classes: isNum ? 'num' : null,
      attributes: {
        'scope': 'col',
        if (isSelected) 'aria-sort': sortAscending ? 'ascending' : 'descending',
      },
      [
        button(
          classes: 'sort-button',
          type: .button,
          attributes: {'aria-describedby': tooltipId},
          onClick: () => onSort(column),
          [
            .text(label),
            const span(
              classes: 'bench-th-info',
              attributes: {'aria-hidden': 'true'},
              [Icon(MaterialSymbols.info, size: '16px')],
            ),
            if (isSelected)
              span(
                classes: 'sort-indicator',
                attributes: const {'aria-hidden': 'true'},
                [.text(sortAscending ? '▲' : '▼')],
              ),
          ],
        ),
        span(
          id: tooltipId,
          classes: 'bench-th-tooltip',
          attributes: const {'role': 'tooltip'},
          [.text(tooltip)],
        ),
      ],
    );
  }

  /// The provider logo and the agent and model names for [entry].
  List<Component> _agentModel(BenchComparisonEntry entry) => [
    if (providerLogos[entry.modelProvider.toLowerCase()] case final logo?)
      img(
        classes: 'provider-logo',
        src: logo,
        // The model name already identifies the provider,
        // so the logo is decorative.
        alt: '',
        width: 20,
        height: 20,
      ),
    span(classes: 'agent-model-names', [
      span(classes: 'agent-name', [.text(entry.agent)]),
      span(classes: 'model-name', [
        .text(entry.model),
        span(
          classes: 'reasoning-effort',
          attributes: {'title': 'Reasoning effort: ${entry.reasoningEffort}'},
          [.text(entry.reasoningEffort)],
        ),
      ]),
    ]),
  ];

  /// Whether the viewport is at least as wide as the `lg` breakpoint,
  /// where rows are click targets. Matches `$row-click-breakpoint` in
  /// `_flutterbench-table.scss`.
  static bool get _isWideScreen =>
      web.window.matchMedia('(min-width: 1024px)').matches;

  static Component _metricCell(String value) =>
      td(classes: 'num', [.text(value)]);
}
