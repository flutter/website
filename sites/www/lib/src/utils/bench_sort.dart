// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

/// Sorting for the Flutter Bench leaderboard.
library;

import '../models/content/flutter_bench.dart';

/// The leaderboard columns that can be sorted.
enum SortColumn {
  agentModel,
  avgScore,
  passRate,
  passAtK,
  tokens,
  cost;

  /// The column that breaks ties when this column is the primary sort.
  ///
  /// Pass@K ties are broken by Pass^K, and every other column's ties by
  /// Pass@K. This matches the Kaggle leaderboard. There's no third level.
  SortColumn get tiebreaker => this == passAtK ? passRate : passAtK;

  /// This column's value for [entry], or `null` if it's missing.
  ///
  /// [agentModel] has no numeric value; it sorts by name instead.
  num? valueOf(BenchComparisonEntry entry) {
    final metrics = entry.baselineMetrics;
    return switch (this) {
      agentModel => null,
      avgScore => metrics?.avgScore,
      passRate => metrics?.passRate,
      passAtK => metrics?.passAtKRate,
      tokens => metrics?.totalTokens,
      cost => metrics?.totalCost,
    };
  }
}

/// Sorts [entries] in place by [column], then by its
/// [SortColumn.tiebreaker], both in the same direction.
///
/// Missing values, such as unavailable cost, always sort last.
void sortEntries(
  List<BenchComparisonEntry> entries, {
  required SortColumn column,
  required bool ascending,
}) {
  int compareBy(
    SortColumn sortColumn,
    BenchComparisonEntry first,
    BenchComparisonEntry second,
  ) {
    if (sortColumn == SortColumn.agentModel) {
      final cmp = first.displayKey.compareTo(second.displayKey);
      return ascending ? cmp : -cmp;
    }

    final firstValue = sortColumn.valueOf(first);
    final secondValue = sortColumn.valueOf(second);
    if (firstValue == null || secondValue == null) {
      if (firstValue == secondValue) return 0;
      return firstValue == null ? 1 : -1;
    }
    final cmp = firstValue.compareTo(secondValue);
    return ascending ? cmp : -cmp;
  }

  entries.sort((first, second) {
    final primary = compareBy(column, first, second);
    return primary != 0 ? primary : compareBy(column.tiebreaker, first, second);
  });
}
