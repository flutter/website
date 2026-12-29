// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../utils/data_utils.dart';

/// A chart of the range of tasks in the Flutter Bench launch suite,
/// anchored by one focused task on the left
/// and one open-ended greenfield app task on the right.
///
/// Reads the total task count from `content/flutterbench/dataset_tasks.json`,
/// and renders nothing if there are no tasks.
/// Used from Markdown as `<TaskSpectrum />`.
class TaskSpectrum extends StatelessComponent {
  const TaskSpectrum({super.key});

  @override
  Component build(BuildContext context) {
    final data = context.decodeJsonObject(
      'flutterbench.dataset_tasks',
      (json) => json,
    );
    final tasks = (data['tasks'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .toList();
    final total = tasks.length;
    if (total == 0) return const .empty();

    return div(
      classes: 'task-spectrum-card',
      attributes: {
        'role': 'figure',
        'aria-label':
            'Task complexity spectrum across $total launch tasks, ranging from '
            'focused modifications like Fix Layout Overflows to end-to-end '
            'application development like Build a Greenfield Fitness App.',
      },
      [
        div(classes: 'spectrum-header', [
          const h4([.text('Launch suite spectrum')]),
          span(classes: 'spectrum-total-pill', [.text('$total tasks')]),
        ]),
        const div(classes: 'spectrum-axis-labels', [
          span([.text('Focused scope · Existing app')]),
          span([.text('Open-ended · Greenfield app')]),
        ]),
        // A gradient track with two anchored endpoints and
        // smaller nodes standing in for the rest of the suite.
        const div(
          classes: 'spectrum-track',
          attributes: {'aria-hidden': 'true'},
          [
            span(classes: 'spectrum-node anchor-start', []),
            span(classes: 'spectrum-node mid', []),
            span(classes: 'spectrum-node mid', []),
            span(classes: 'spectrum-node mid', []),
            span(classes: 'spectrum-node mid', []),
            span(classes: 'spectrum-node mid', []),
            span(classes: 'spectrum-node anchor-end', []),
          ],
        ),
        div(classes: 'spectrum-anchors', [
          const div(classes: 'spectrum-anchor start', [
            span(classes: 'anchor-pill', [.text('Fix Layout Overflows')]),
            p(classes: 'anchor-caption', [
              .text('Targeted fix inside an existing codebase'),
            ]),
          ]),
          if (total > 2)
            const div(classes: 'spectrum-middle-note', [
              span(attributes: {'aria-hidden': 'true'}, [.text('←')]),
              .text('Other tasks across the spectrum'),
              span(attributes: {'aria-hidden': 'true'}, [.text('→')]),
            ]),
          const div(classes: 'spectrum-anchor end', [
            span(classes: 'anchor-pill', [
              .text('Build a greenfield fitness app'),
            ]),
            p(classes: 'anchor-caption', [
              .text('End-to-end app built from a product spec'),
            ]),
          ]),
        ]),
      ],
    );
  }
}
