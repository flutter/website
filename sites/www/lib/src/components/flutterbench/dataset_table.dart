// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../models/content/flutter_bench.dart';
import '../../utils/bench_format.dart';
import '../../utils/bench_insights.dart';
import '../../utils/data_utils.dart';

/// The table of tasks in the Flutter Bench dataset,
/// showing what a developer asks for in each task.
///
/// Reads its content from `content/flutterbench/dataset_tasks.json`.
/// Used from Markdown as `<DatasetTable />`, or as
/// `<DatasetTable limit="2" />` to show only the first few tasks.
///
/// With `<DatasetTable results />`, it also shows how each task did
/// across every setup in `content/flutterbench/results.json`:
/// its pass rate, average Result Score, and [TaskStatus],
/// sorted from the highest pass rate to the lowest.
class DatasetTable extends StatelessComponent {
  const DatasetTable({this.limit, this.showResults = false, super.key});

  /// Creates a [DatasetTable] from Markdown element attributes.
  static DatasetTable fromAttrs(Map<String, String> attrs) => DatasetTable(
    limit: int.tryParse(attrs['limit'] ?? ''),
    showResults: attrs.containsKey('results'),
  );

  /// The maximum number of tasks to show, or `null` to show all of them.
  final int? limit;

  /// Whether to show each task's results across all setups.
  final bool showResults;

  @override
  Component build(BuildContext context) {
    final data = context.decodeJsonObject(
      'flutterbench.dataset_tasks',
      (json) => json,
    );
    var tasks = (data['tasks'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(_DatasetTask.fromJson)
        .toList();

    var summaries = const <String, TaskSummary>{};
    if (showResults) {
      final results = context.decodeJsonObject(
        'flutterbench.results',
        BenchResults.fromJson,
      );
      summaries = TaskSummary.fromRuns(results.runs);
      final missing = [
        for (final task in tasks)
          if (!summaries.containsKey(task.id)) task.id,
      ];
      if (missing.isNotEmpty) {
        throw StateError(
          'No Flutter Bench results for dataset tasks: ${missing.join(', ')}',
        );
      }
      tasks.sort((left, right) {
        final first = summaries[left.id]!;
        final second = summaries[right.id]!;
        final byPassRate = second.passRate.compareTo(first.passRate);
        return byPassRate != 0
            ? byPassRate
            : second.averageScore.compareTo(first.averageScore);
      });
    }
    if (limit case final limit?) tasks = tasks.take(limit).toList();

    return div(classes: 'table-wrapper dataset-table-wrapper', [
      table(
        classes: [
          'dataset-table',
          if (showResults) 'with-results',
        ].join(' '),
        [
          thead([
            tr([
              const th(attributes: {'scope': 'col'}, [.text('Task')]),
              const th(
                attributes: {'scope': 'col'},
                [.text('Developer intent')],
              ),
              if (showResults) ...const [
                th(attributes: {'scope': 'col'}, [.text('Pass rate')]),
                th(attributes: {'scope': 'col'}, [.text('Avg score')]),
                th(attributes: {'scope': 'col'}, [.text('Status')]),
              ],
            ]),
          ]),
          tbody([
            for (final task in tasks)
              tr([
                td(classes: 'task-name', [.text(task.name)]),
                // Labels for the stacked card layout on narrow screens.
                td(
                  classes: 'developer-request',
                  attributes: const {'data-label': 'Developer intent'},
                  [.text(task.developerRequest)],
                ),
                if (summaries[task.id] case final summary?) ...[
                  td(
                    classes: 'stat',
                    attributes: const {'data-label': 'Pass rate'},
                    [_statBar(summary.passRate, 'pass-rate')],
                  ),
                  td(
                    classes: 'stat',
                    attributes: const {'data-label': 'Avg score'},
                    [_statBar(summary.averageScore, 'avg-score')],
                  ),
                  td(
                    attributes: const {'data-label': 'Status'},
                    [
                      span(
                        classes: 'task-status status-${summary.status.name}',
                        [.text(summary.status.label)],
                      ),
                    ],
                  ),
                ],
              ]),
          ]),
        ],
      ),
    ]);
  }

  /// A percentage with a bar showing its size, such as for a pass rate.
  ///
  /// The bar is decorative; the percentage carries the value.
  static Component _statBar(double fraction, String kind) {
    final percent = (fraction * 100).clamp(0, 100);
    return span(classes: 'stat-bar $kind', [
      span(classes: 'stat-value', [
        .text(formatPercent(fraction, decimals: 0)),
      ]),
      span(
        classes: 'stat-track',
        attributes: const {'aria-hidden': 'true'},
        [
          span(
            classes: 'stat-fill',
            attributes: {'style': 'width: ${percent.toStringAsFixed(1)}%;'},
            const [],
          ),
        ],
      ),
    ]);
  }
}

/// A single task row in [DatasetTable].
final class _DatasetTask {
  const _DatasetTask({
    required this.id,
    required this.name,
    required this.developerRequest,
  });

  factory _DatasetTask.fromJson(Map<String, Object?> json) => _DatasetTask(
    id: json['cuj'] as String,
    name: json['name'] as String,
    developerRequest: json['developer_request'] as String,
  );

  /// The task's ID in the results file, such as `overflow-bug`.
  final String id;

  final String name;

  /// What the developer asks the agent to do, in the developer's voice.
  final String developerRequest;
}
