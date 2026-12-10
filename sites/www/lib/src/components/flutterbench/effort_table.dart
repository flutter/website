// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../models/content/flutter_bench.dart';
import '../../utils/bench_format.dart';
import '../../utils/bench_insights.dart';
import '../../utils/data_utils.dart';

/// A table comparing each model's lowest and highest reasoning effort:
/// how its average score and Pass^K change, and how much more it costs.
///
/// Reads its data from `content/flutterbench/results.json`.
/// Used from Markdown as `<EffortTable />`.
class EffortTable extends StatelessComponent {
  const EffortTable({super.key});

  @override
  Component build(BuildContext context) {
    final results = context.decodeJsonObject(
      'flutterbench.results',
      BenchResults.fromJson,
    );
    final comparisons = EffortComparison.fromRuns(results.runs);

    return div(classes: 'table-wrapper effort-table-wrapper', [
      table(classes: 'effort-table', [
        const thead([
          tr([
            th(attributes: {'scope': 'col'}, [.text('Model')]),
            th(attributes: {'scope': 'col'}, [.text('Reasoning effort')]),
            th(
              classes: 'num',
              attributes: {'scope': 'col'},
              [.text('Avg score')],
            ),
            th(
              classes: 'num',
              attributes: {'scope': 'col'},
              [.text('Pass^K tasks')],
            ),
            th(classes: 'num', attributes: {'scope': 'col'}, [.text('Cost')]),
          ]),
        ]),
        tbody([
          for (final comparison in comparisons)
            tr([
              td(classes: 'model', [.text(comparison.model)]),
              td([
                .text(
                  '${comparison.lower.reasoningEffort} → '
                  '${comparison.higher.reasoningEffort}',
                ),
              ]),
              td(classes: 'num', [
                .text(
                  formatDelta(
                    comparison.scoreChange * 100,
                    suffix: ' pts',
                  ).replaceFirst('-', '−'),
                ),
              ]),
              td(classes: 'num', [
                .text(
                  '${comparison.lower.metrics.passedTaskCount} → '
                  '${comparison.higher.metrics.passedTaskCount}',
                ),
              ]),
              td(classes: 'num', [
                .text('${comparison.costMultiplier.toStringAsFixed(1)}×'),
              ]),
            ]),
        ]),
      ]),
    ]);
  }
}
