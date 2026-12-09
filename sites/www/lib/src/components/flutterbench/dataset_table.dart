// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../utils/data_utils.dart';
import '../../utils/inline_code.dart';

/// The table of tasks in the Flutter Bench dataset,
/// showing what a developer asks for in each task and what's evaluated.
///
/// Reads its content from `content/flutterbench/dataset_tasks.json`.
/// Used from Markdown as `<DatasetTable />`, or as
/// `<DatasetTable limit="2" />` to show only the first few tasks.
class DatasetTable extends StatelessComponent {
  const DatasetTable({this.limit, super.key});

  /// Creates a [DatasetTable] from Markdown element attributes.
  static DatasetTable fromAttrs(Map<String, String> attrs) =>
      DatasetTable(limit: int.tryParse(attrs['limit'] ?? ''));

  /// The maximum number of tasks to show, or `null` to show all of them.
  final int? limit;

  @override
  Component build(BuildContext context) {
    final data = context.decodeJsonObject(
      'flutterbench.dataset_tasks',
      (json) => json,
    );
    var tasks = (data['tasks'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(_DatasetTask.fromJson);
    if (limit case final limit?) tasks = tasks.take(limit);

    return div(classes: 'table-wrapper dataset-table-wrapper', [
      table(classes: 'dataset-table', [
        const thead([
          tr([
            th(attributes: {'scope': 'col'}, [.text('Name')]),
            th(attributes: {'scope': 'col'}, [.text('Developer intent')]),
            th(attributes: {'scope': 'col'}, [.text('Evaluates')]),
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
              td(
                attributes: const {'data-label': 'Evaluates'},
                withInlineCode(task.evaluates),
              ),
            ]),
        ]),
      ]),
    ]);
  }
}

/// A single task row in [DatasetTable].
final class _DatasetTask {
  const _DatasetTask({
    required this.name,
    required this.developerRequest,
    required this.evaluates,
  });

  factory _DatasetTask.fromJson(Map<String, Object?> json) => _DatasetTask(
    name: json['name'] as String,
    developerRequest: json['developer_request'] as String,
    evaluates: json['evaluates'] as String,
  );

  final String name;

  /// What the developer asks the agent to do, in the developer's voice.
  final String developerRequest;

  /// What the task grades, and optionally what's out of scope.
  ///
  /// Backtick-delimited spans render as inline code.
  final String evaluates;
}
