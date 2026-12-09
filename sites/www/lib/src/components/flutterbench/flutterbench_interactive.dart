// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../models/content/flutter_bench.dart';
import 'bench_controls.dart';
import 'bench_detail_drawer.dart';
import 'bench_table.dart';
import 'bench_value_chart.dart';

/// Client-hydrated interactive leaderboard.
///
/// Receives the benchmark results file as raw JSON (serialized by
/// Jaspr across the server→client boundary) and handles filtering,
/// sorting, and the detail drawer.
///
/// This is kept separate from `FlutterBenchPage` (the server-side
/// page wrapper) to avoid importing `data_utils.dart` and
/// `jaspr_content`, which aren't available on the web platform.
@client
class FlutterBenchInteractive extends StatefulComponent {
  const FlutterBenchInteractive({
    required this.rawResultsJson,
    required this.rawDatasetJson,
    this.providerLogos = const {},
    super.key,
  });

  /// The contents of the results file, decoded with [BenchResults.fromJson].
  final Map<String, Object?> rawResultsJson;

  /// The contents of `content/flutterbench/dataset_tasks.json`,
  /// used to describe what each task evaluates in the detail drawer.
  final Map<String, Object?> rawDatasetJson;

  /// Logo image URLs keyed by model provider, such as `google`.
  ///
  /// Resolved on the server, because asset paths can't be resolved
  /// on the client.
  final Map<String, String> providerLogos;

  @override
  State<FlutterBenchInteractive> createState() =>
      _FlutterBenchInteractiveState();
}

class _FlutterBenchInteractiveState extends State<FlutterBenchInteractive> {
  String? _selectedAgent;
  String? _selectedModel;
  SortColumn _sortColumn = SortColumn.passAtK;
  bool _sortAscending = false;

  /// The pairing shown in the detail drawer, or `null` if it's closed.
  BenchComparisonEntry? _selectedEntry;

  late BenchSnapshot _snapshot;
  late List<BenchComparisonEntry> _allComparisons;

  /// What each task evaluates, keyed by both the dataset task's CUJ ID
  /// (which matches [BenchTask.id]) and its name.
  late Map<String, String> _taskEvaluations;

  @override
  void initState() {
    super.initState();
    final results = BenchResults.fromJson(component.rawResultsJson);
    _snapshot = results.snapshot;
    _allComparisons = BenchComparisonEntry.fromRuns(results.runs);
    _taskEvaluations = _parseTaskEvaluations(component.rawDatasetJson);
  }

  static Map<String, String> _parseTaskEvaluations(Map<String, Object?> json) {
    final tasks = (json['tasks'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>();
    return {
      for (final task in tasks)
        if (task['evaluates'] case final String evaluates) ...{
          if (task['name'] case final String name) name: evaluates,
          if (task['cuj'] case final String cuj when cuj != '-') cuj: evaluates,
        },
    };
  }

  @override
  Component build(BuildContext context) {
    final availableAgents = {for (final c in _allComparisons) c.agent}.toList()
      ..sort();
    // Only offer models that the selected agent was evaluated with.
    final availableModels = {
      for (final c in _allComparisons)
        if (_selectedAgent == null || c.agent == _selectedAgent) c.model,
    }.toList()..sort();

    final filtered = [
      for (final entry in _allComparisons)
        if ((_selectedAgent == null || entry.agent == _selectedAgent) &&
            (_selectedModel == null || entry.model == _selectedModel))
          entry,
    ];
    _sort(filtered);

    return div(classes: 'bench-interactive', [
      div(classes: 'container', [
        BenchControls(
          selectedAgent: _selectedAgent,
          selectedModel: _selectedModel,
          availableAgents: availableAgents,
          availableModels: availableModels,
          onAgentChanged: (agent) => setState(() {
            _selectedAgent = agent;
            // The selected model might not exist for the new agent.
            _selectedModel = null;
          }),
          onModelChanged: (model) => setState(() => _selectedModel = model),
          onClearFilters: () => setState(() {
            _selectedAgent = null;
            _selectedModel = null;
          }),
          snapshotLabel:
              '${_snapshot.label} results · '
              'Flutter ${_snapshot.environment.flutterVersion} · '
              'Dart ${_snapshot.environment.dartVersion}',
        ),
        BenchTable(
          entries: filtered,
          snapshot: _snapshot,
          providerLogos: component.providerLogos,
          sortColumn: _sortColumn,
          sortAscending: _sortAscending,
          onSort: (column) => setState(() {
            if (_sortColumn == column) {
              _sortAscending = !_sortAscending;
            } else {
              _sortColumn = column;
              _sortAscending = false;
            }
          }),
          onRowSelected: (entry) => setState(() => _selectedEntry = entry),
          selectedEntry: _selectedEntry,
        ),
        BenchValueChart(
          entries: filtered,
          providerLogos: component.providerLogos,
          onPointSelected: (entry) => setState(() => _selectedEntry = entry),
        ),
      ]),
      BenchDetailDrawer(
        entry: _selectedEntry,
        snapshot: _snapshot,
        taskEvaluations: _taskEvaluations,
        onClose: () => setState(() => _selectedEntry = null),
      ),
    ]);
  }

  /// Sorts [entries] in place by the selected column.
  ///
  /// Missing values, such as unavailable cost, always sort last.
  void _sort(List<BenchComparisonEntry> entries) {
    num? valueOf(BenchComparisonEntry entry) {
      final metrics = entry.baselineMetrics;
      return switch (_sortColumn) {
        SortColumn.agentModel => null,
        SortColumn.avgScore => metrics?.avgScore,
        SortColumn.passRate => metrics?.passRate,
        SortColumn.passAtK => metrics?.passAtKRate,
        SortColumn.tokens => metrics?.totalTokens,
        SortColumn.cost => metrics?.totalCost,
      };
    }

    entries.sort((first, second) {
      if (_sortColumn == SortColumn.agentModel) {
        final cmp = first.displayKey.compareTo(second.displayKey);
        return _sortAscending ? cmp : -cmp;
      }

      final aVal = valueOf(first);
      final bVal = valueOf(second);
      if (aVal == null || bVal == null) {
        if (aVal == bVal) return 0;
        return aVal == null ? 1 : -1;
      }
      final cmp = aVal.compareTo(bVal);
      return _sortAscending ? cmp : -cmp;
    });
  }
}
