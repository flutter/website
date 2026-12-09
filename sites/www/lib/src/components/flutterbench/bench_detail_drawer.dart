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
import '../../utils/inline_code.dart';

/// A slide-over drawer with the details of one agent and model pairing.
///
/// Displays:
/// 1. Top-level metric summary cards.
/// 2. Outcome and Quality breakdown cards,
///    weighted by the snapshot's scoring.
/// 3. A per-task table, with rows that expand to show
///    what each task evaluates.
///
/// The drawer is a native `<dialog>` opened with `showModal()`,
/// so the browser traps focus, makes the page behind it inert,
/// closes it on Escape, and restores focus when it closes.
class BenchDetailDrawer extends StatefulComponent {
  const BenchDetailDrawer({
    required this.entry,
    required this.snapshot,
    required this.onClose,
    this.taskEvaluations = const {},
    super.key,
  });

  /// The pairing to show, or `null` when the drawer is closed.
  final BenchComparisonEntry? entry;

  /// Snapshot metadata, used for the scoring weights.
  final BenchSnapshot snapshot;

  /// Called after the drawer closes, however the user closed it.
  final VoidCallback onClose;

  /// What each task evaluates, keyed by [BenchTask.id] or [BenchTask.name].
  ///
  /// Tasks with an entry can be expanded in the per-task table
  /// to reveal the description.
  final Map<String, String> taskEvaluations;

  @override
  State<BenchDetailDrawer> createState() => _BenchDetailDrawerState();
}

class _BenchDetailDrawerState extends State<BenchDetailDrawer> {
  static const _titleId = 'bench-drawer-title';

  final _dialogKey = GlobalNodeKey<web.HTMLDialogElement>();

  /// The pairing being rendered.
  ///
  /// Unlike [BenchDetailDrawer.entry], this stays set after the drawer
  /// closes, so the content doesn't disappear during the exit transition.
  BenchComparisonEntry? _shownEntry;

  BenchScoring get _scoring => component.snapshot.scoring;

  @override
  void initState() {
    super.initState();
    _shownEntry = component.entry;
  }

  @override
  void didUpdateComponent(BenchDetailDrawer oldComponent) {
    super.didUpdateComponent(oldComponent);
    final entry = component.entry;
    if (entry != null) _shownEntry = entry;

    if (entry != null && oldComponent.entry == null) {
      // Open after this frame, once the content is in the DOM,
      // so `autofocus` lands on the close button.
      context.binding.addPostFrameCallback(() {
        final dialog = _dialogKey.currentNode;
        if (mounted && dialog != null && !dialog.open) dialog.showModal();
      });
    } else if (entry == null && oldComponent.entry != null) {
      final dialog = _dialogKey.currentNode;
      if (dialog != null && dialog.open) dialog.close();
    }
  }

  /// Closes the drawer when the user clicks the backdrop.
  ///
  /// `closedby="any"` handles this natively where it's supported.
  /// Clicks on the backdrop target the dialog itself,
  /// at a point outside its box.
  void _onDialogClick(web.Event event) {
    final dialog = _dialogKey.currentNode;
    if (dialog == null || event.target != dialog) return;
    final click = event as web.MouseEvent;
    final rect = dialog.getBoundingClientRect();
    final isOutside =
        click.clientX < rect.left ||
        click.clientX > rect.right ||
        click.clientY < rect.top ||
        click.clientY > rect.bottom;
    if (isOutside) dialog.close();
  }

  void _close() => _dialogKey.currentNode?.close();

  @override
  Component build(BuildContext context) {
    final entry = _shownEntry;

    return Component.element(
      key: _dialogKey,
      tag: 'dialog',
      classes: 'bench-drawer',
      attributes: const {'aria-labelledby': _titleId, 'closedby': 'any'},
      events: {
        'click': _onDialogClick,
        'close': (_) => component.onClose(),
      },
      children: [if (entry != null) ..._buildContent(entry)],
    );
  }

  List<Component> _buildContent(BenchComparisonEntry entry) {
    final metrics = entry.baselineMetrics;

    return [
      div(classes: 'drawer-header', [
        div(classes: 'drawer-title-group', [
          span(classes: 'drawer-agent-badge', [.text(entry.agent)]),
          h2(id: _titleId, classes: 'drawer-model-title', [
            .text(entry.model),
          ]),
          span(classes: 'drawer-reasoning-effort', [
            .text('Reasoning effort: ${entry.reasoningEffort}'),
          ]),
        ]),
        button(
          classes: 'drawer-close-btn',
          type: .button,
          autofocus: true,
          attributes: const {'aria-label': 'Close details'},
          onClick: _close,
          const [
            span(attributes: {'aria-hidden': 'true'}, [.text('✕')]),
          ],
        ),
      ]),
      div(classes: 'drawer-body', [
        const h3(classes: 'section-heading', [.text('Performance Overview')]),
        _buildSummaryCards(metrics),
        h3(classes: 'section-heading', [
          .text(
            'Result Score Breakdown '
            '(${_scoring.outcomePercent}% / ${_scoring.qualityPercent}%)',
          ),
        ]),
        _buildBreakdownCards(metrics),
        const h3(classes: 'section-heading', [
          .text('Benchmark Tasks Breakdown'),
        ]),
        _TaskBreakdownTable(
          key: ValueKey(entry.displayKey),
          tasks: entry.baselineRun?.tasks ?? const [],
          taskEvaluations: component.taskEvaluations,
          trialsPerTask: component.snapshot.trialsPerTask,
        ),
      ]),
    ];
  }

  Component _buildSummaryCards(BenchRunMetrics? metrics) {
    return div(classes: 'metric-cards-grid', [
      _buildSummaryCard(
        label: 'Average Result Score',
        value: formatScoreWithSd(metrics?.avgScore, metrics?.scoreSd),
      ),
      _buildSummaryCard(
        label: 'Pass@K',
        value: formatPercent(metrics?.passAtKRate),
      ),
      _buildSummaryCard(
        label: 'Pass^K',
        value: formatPercent(metrics?.passRate),
      ),
      _buildSummaryCard(
        label: 'Avg Total Tokens',
        value: formatTokens(metrics?.totalTokens),
      ),
      _buildSummaryCard(
        label: 'Avg Total Cost',
        value: formatCost(metrics?.totalCost),
      ),
    ]);
  }

  Component _buildBreakdownCards(BenchRunMetrics? metrics) {
    return div(classes: 'breakdown-cards-grid', [
      _buildBreakdownCard(
        'Outcome (${_scoring.outcomePercent}%)',
        'pill-outcome',
        formatPercent(metrics?.avgOutcome),
      ),
      _buildBreakdownCard(
        'Quality (${_scoring.qualityPercent}%)',
        'pill-quality',
        formatPercent(metrics?.avgQuality),
      ),
    ]);
  }

  Component _buildSummaryCard({required String label, required String value}) {
    return div(classes: 'summary-metric-card', [
      span(classes: 'card-label', [.text(label)]),
      span(classes: 'card-value', [.text(value)]),
    ]);
  }

  Component _buildBreakdownCard(
    String label,
    String pillClass,
    String value,
  ) {
    return div(classes: 'breakdown-card', [
      span(classes: 'pill-label $pillClass', [.text(label)]),
      span(classes: 'large-value', [.text(value)]),
    ]);
  }
}

/// The per-task breakdown table in [BenchDetailDrawer].
///
/// Each task with a description in `taskEvaluations` acts as
/// an expansion panel: tapping anywhere on its row reveals
/// a full-width row beneath it describing what the task evaluates.
/// A full-width row is used rather than a tooltip so the description
/// stays readable on narrow screens, where the table scrolls horizontally.
class _TaskBreakdownTable extends StatefulComponent {
  const _TaskBreakdownTable({
    required this.tasks,
    required this.taskEvaluations,
    required this.trialsPerTask,
    super.key,
  });

  final List<BenchTask> tasks;
  final Map<String, String> taskEvaluations;

  /// The number of trials each task is planned to run.
  final int trialsPerTask;

  @override
  State<_TaskBreakdownTable> createState() => _TaskBreakdownTableState();
}

class _TaskBreakdownTableState extends State<_TaskBreakdownTable> {
  /// The IDs of the tasks whose descriptions are expanded.
  final Set<String> _expandedTaskIds = {};

  static const _columnCount = 6;

  /// The column the tasks are sorted by, or `null` for the results order.
  _TaskColumn? _sortColumn;
  bool _sortAscending = false;

  void _toggle(String taskId) => setState(() {
    if (!_expandedTaskIds.remove(taskId)) _expandedTaskIds.add(taskId);
  });

  /// Sorts by [column], reversing the direction if it's already selected.
  ///
  /// Names sort A to Z first; numbers sort highest first.
  void _sortBy(_TaskColumn column) => setState(() {
    if (_sortColumn == column) {
      _sortAscending = !_sortAscending;
    } else {
      _sortColumn = column;
      _sortAscending = column == _TaskColumn.name;
    }
  });

  /// The tasks in the selected order.
  List<BenchTask> get _sortedTasks {
    final column = _sortColumn;
    if (column == null) return component.tasks;
    return [...component.tasks]..sort((first, second) {
      final cmp = column.compare(first, second);
      return _sortAscending ? cmp : -cmp;
    });
  }

  @override
  Component build(BuildContext context) {
    final tasks = _sortedTasks;
    final hasShortTasks = component.tasks.any(
      (task) =>
          task.trials.isNotEmpty &&
          task.trials.length < component.trialsPerTask,
    );

    return div(classes: 'per-task-breakdown', [
      div(classes: 'per-task-table-wrapper', [
        table(classes: 'per-task-table', [
          thead([
            tr([for (final column in _TaskColumn.values) _header(column)]),
          ]),
          tbody([
            if (tasks.isEmpty)
              const tr([
                td(
                  attributes: {'colspan': '$_columnCount'},
                  [.text('No results yet for this agent and model.')],
                ),
              ]),
            for (final (index, task) in tasks.indexed)
              ..._buildTaskRows(task, index),
          ]),
        ]),
      ]),
      if (hasShortTasks)
        p(classes: 'per-task-note', [
          .text(
            'Some tasks show fewer than ${component.trialsPerTask} trials. '
            'Trials that hit an infrastructure error or an unexpected '
            "exception are excluded, so they don't skew the results.",
          ),
        ]),
    ]);
  }

  /// A sortable column header.
  Component _header(_TaskColumn column) {
    final isSelected = _sortColumn == column;
    return th(
      classes: column.isNum ? 'num' : null,
      attributes: {
        'scope': 'col',
        'title': ?column.title,
        if (isSelected)
          'aria-sort': _sortAscending ? 'ascending' : 'descending',
      },
      [
        button(
          classes: 'task-sort-button',
          type: .button,
          onClick: () => _sortBy(column),
          [
            .text(column.label),
            if (isSelected)
              span(
                classes: 'sort-indicator',
                attributes: const {'aria-hidden': 'true'},
                [.text(_sortAscending ? '▲' : '▼')],
              ),
          ],
        ),
      ],
    );
  }

  List<Component> _buildTaskRows(BenchTask task, int index) {
    final evaluation =
        component.taskEvaluations[task.id] ??
        component.taskEvaluations[task.name];
    final expandable = evaluation != null;
    final expanded = expandable && _expandedTaskIds.contains(task.id);
    final detailId = 'task-detail-$index';
    final metrics = task.metrics;

    return [
      tr(
        classes: [
          'task-row',
          if (expandable) 'expandable',
          if (expanded) 'expanded',
        ].join(' '),
        // The whole row is the tap target. The button inside the
        // first cell provides keyboard and screen reader access;
        // its click bubbles up to this handler.
        events: expandable ? events(onClick: () => _toggle(task.id)) : null,
        [
          td([
            if (expandable)
              button(
                classes: 'task-toggle',
                type: .button,
                attributes: {
                  'aria-expanded': '$expanded',
                  'aria-controls': detailId,
                },
                [
                  const Icon(
                    MaterialSymbols.expand_more,
                    size: '20px',
                    classes: ['task-toggle-icon'],
                  ),
                  strong([.text(task.name)]),
                ],
              )
            else
              strong([.text(task.name)]),
          ]),
          td(
            classes: 'num',
            attributes: const {'data-label': 'Result Score'},
            [
              strong([.text(formatPercent(metrics.resultScore))]),
            ],
          ),
          td(
            classes: 'num',
            attributes: const {'data-label': 'Outcome'},
            [.text(formatPercent(metrics.outcome))],
          ),
          td(
            classes: 'num',
            attributes: const {'data-label': 'Quality'},
            [.text(formatPercent(metrics.quality))],
          ),
          td(
            classes: 'num',
            attributes: const {'data-label': 'Trials Passed'},
            [
              .text(
                // Tasks can run fewer trials than planned,
                // so use each task's own trial count.
                task.trials.isEmpty
                    ? missingValue
                    : formatFraction(
                        metrics.passedTrialCount,
                        task.trials.length,
                      ),
              ),
            ],
          ),
          td(
            classes: 'num',
            attributes: const {'data-label': 'Avg Tokens'},
            [.text(formatTokens(metrics.meanTokens))],
          ),
        ],
      ),
      if (expandable)
        tr(
          id: detailId,
          classes: 'task-detail-row',
          attributes: {if (!expanded) 'hidden': ''},
          [
            td(
              attributes: const {'colspan': '$_columnCount'},
              [
                div(classes: 'task-detail', [
                  const span(classes: 'task-detail-label', [
                    .text('What we evaluate'),
                  ]),
                  p(withInlineCode(evaluation)),
                ]),
              ],
            ),
          ],
        ),
    ];
  }
}

/// The sortable columns of the per-task breakdown table.
enum _TaskColumn {
  name('Task Name'),
  resultScore('Result Score', isNum: true),
  outcome('Outcome', isNum: true),
  quality('Quality', isNum: true),
  trialsPassed(
    'Trials Passed',
    isNum: true,
    title: 'Trials passed out of trials run',
  ),
  avgTokens('Avg Tokens', isNum: true);

  const _TaskColumn(this.label, {this.isNum = false, this.title});

  /// The header text.
  final String label;

  /// Whether the column holds right-aligned numbers.
  final bool isNum;

  /// An optional tooltip for the header.
  final String? title;

  /// Compares [first] and [second] by this column, in ascending order.
  int compare(BenchTask first, BenchTask second) => switch (this) {
    name => first.name.toLowerCase().compareTo(second.name.toLowerCase()),
    resultScore => first.metrics.resultScore.compareTo(
      second.metrics.resultScore,
    ),
    outcome => first.metrics.outcome.compareTo(second.metrics.outcome),
    quality => first.metrics.quality.compareTo(second.metrics.quality),
    trialsPassed => _passedFraction(first).compareTo(_passedFraction(second)),
    avgTokens => first.metrics.meanTokens.compareTo(second.metrics.meanTokens),
  };

  /// The fraction of [task]'s trials that passed, or -1 if it has none,
  /// so tasks without trials sort last when sorting highest first.
  static double _passedFraction(BenchTask task) => task.trials.isEmpty
      ? -1
      : task.metrics.passedTrialCount / task.trials.length;
}
