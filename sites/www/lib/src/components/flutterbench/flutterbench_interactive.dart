// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../models/content/flutter_bench.dart';
import 'bench_table.dart';

/// Client-hydrated interactive leaderboard.
///
/// Receives the benchmark results file as raw JSON (serialized by
/// Jaspr across the server→client boundary) and handles sorting.
///
/// This is kept separate from `FlutterBenchPage` (the server-side
/// page wrapper) to avoid importing `data_utils.dart` and
/// `jaspr_content`, which aren't available on the web platform.
@client
class FlutterBenchInteractive extends StatefulComponent {
  const FlutterBenchInteractive({required this.rawResultsJson, super.key});

  /// The contents of the results file, decoded with [BenchResults.fromJson].
  final Map<String, Object?> rawResultsJson;

  @override
  State<FlutterBenchInteractive> createState() =>
      _FlutterBenchInteractiveState();
}

class _FlutterBenchInteractiveState extends State<FlutterBenchInteractive> {
  SortColumn _sortColumn = SortColumn.avgScore;
  bool _sortAscending = false;

  late BenchSnapshot _snapshot;
  late List<BenchComparisonEntry> _allComparisons;

  @override
  void initState() {
    super.initState();
    final results = BenchResults.fromJson(component.rawResultsJson);
    _snapshot = results.snapshot;
    _allComparisons = BenchComparisonEntry.fromRuns(results.runs);
  }

  @override
  Component build(BuildContext context) {
    final sorted = [..._allComparisons];
    _sort(sorted);

    return div(classes: 'bench-interactive', [
      div(classes: 'container', [
        BenchTable(
          entries: sorted,
          snapshot: _snapshot,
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
        ),
      ]),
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
