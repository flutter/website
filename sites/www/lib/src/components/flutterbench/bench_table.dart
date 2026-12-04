// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../models/content/flutter_bench.dart';
import '../../utils/bench_format.dart';

/// The leaderboard columns that can be sorted.
enum SortColumn { agentModel, avgScore, passRate, passAtK, tokens, cost }

/// The leaderboard table, with sortable headers
/// and right-aligned, formatted numbers.
///
/// Shows the baseline metrics of each agent and model pairing.
class BenchTable extends StatelessComponent {
  const BenchTable({
    required this.entries,
    required this.snapshot,
    required this.sortColumn,
    required this.sortAscending,
    required this.onSort,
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

  @override
  Component build(BuildContext context) {
    final scoring = snapshot.scoring;

    return div(classes: 'bench-table-card', [
      div(classes: 'bench-table-scroll', [
        table(classes: 'bench-table', [
          thead([
            tr([
              _buildHeader(
                label: 'Agent / Model',
                column: SortColumn.agentModel,
                isNum: false,
              ),
              _buildHeader(
                label: 'Average Result Score (%)',
                column: SortColumn.avgScore,
                isNum: true,
                title:
                    'Mean Result Score: Outcome (${scoring.outcomePercent}%) + '
                    'Quality (${scoring.qualityPercent}%) (mean ± SD)',
              ),
              _buildHeader(
                label: 'Pass^K Rate (%)',
                column: SortColumn.passRate,
                isNum: true,
                title:
                    'Percentage of tasks where every trial passed '
                    '(a trial passes when its Outcome is 1.0)',
              ),
              _buildHeader(
                label: 'Pass@K Rate (%)',
                column: SortColumn.passAtK,
                isNum: true,
                title: 'Percentage of tasks where at least one trial passed',
              ),
              _buildHeader(
                label: 'Avg Tokens',
                column: SortColumn.tokens,
                isNum: true,
                title: 'Mean token usage per task run',
              ),
              _buildHeader(
                label: 'Avg Cost',
                column: SortColumn.cost,
                isNum: true,
                title: 'Mean cost in USD per task run',
              ),
            ]),
          ]),
          tbody([
            for (final entry in entries)
              tr(classes: 'bench-row', [
                td(classes: 'agent-model-cell', [
                  span(classes: 'agent-name', [.text(entry.agent)]),
                  span(classes: 'model-name', [
                    .text(entry.model),
                    span(
                      classes: 'reasoning-effort',
                      attributes: {
                        'title': 'Reasoning effort: ${entry.reasoningEffort}',
                      },
                      [.text(entry.reasoningEffort)],
                    ),
                  ]),
                ]),
                _metricCell(
                  formatScoreWithSd(
                    entry.baselineMetrics?.avgScore,
                    entry.baselineMetrics?.scoreSd,
                  ),
                ),
                _metricCell(formatPercent(entry.baselineMetrics?.passRate)),
                _metricCell(formatPercent(entry.baselineMetrics?.passAtKRate)),
                _metricCell(formatTokens(entry.baselineMetrics?.avgTokens)),
                _metricCell(formatCost(entry.baselineMetrics?.avgCost)),
              ]),
          ]),
        ]),
      ]),
    ]);
  }

  Component _buildHeader({
    required String label,
    required SortColumn column,
    required bool isNum,
    String? title,
  }) {
    final isSelected = sortColumn == column;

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
          attributes: {'title': ?title},
          onClick: () => onSort(column),
          [
            .text(label),
            if (isSelected)
              span(
                classes: 'sort-indicator',
                attributes: const {'aria-hidden': 'true'},
                [.text(sortAscending ? '▲' : '▼')],
              ),
          ],
        ),
      ],
    );
  }

  static Component _metricCell(String value) =>
      td(classes: 'num', [.text(value)]);
}
