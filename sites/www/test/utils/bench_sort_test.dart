// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:flutter_website/src/models/content/flutter_bench.dart';
import 'package:flutter_website/src/utils/bench_sort.dart';
import 'package:test/test.dart';

void main() {
  group('SortColumn.tiebreaker', () {
    test('breaks Pass@K ties by Pass^K and every other tie by Pass@K', () {
      expect(SortColumn.passAtK.tiebreaker, SortColumn.passRate);
      for (final column in SortColumn.values) {
        if (column == SortColumn.passAtK) continue;
        expect(column.tiebreaker, SortColumn.passAtK, reason: column.name);
      }
    });
  });

  group('sortEntries', () {
    final a = _entry('A', passAtK: 0.6, passRate: 0.2, avgScore: 0.8);
    final b = _entry('B', passAtK: 0.6, passRate: 0.4, avgScore: 0.8);
    final c = _entry('C', passAtK: 0.4, passRate: 0.4, avgScore: 0.9);
    final d = _entry('D', passAtK: 0.8, passRate: 0.4, avgScore: 0.8);

    test('breaks Pass@K ties by Pass^K', () {
      final entries = [a, b, c, d];
      sortEntries(entries, column: SortColumn.passAtK, ascending: false);
      expect(entries, [d, b, a, c]);
    });

    test('breaks other ties by Pass@K, in the same direction', () {
      final entries = [c, a, d, b];
      sortEntries(entries, column: SortColumn.passRate, ascending: false);
      expect(entries.map((e) => e.model), ['D', 'B', 'C', 'A']);

      sortEntries(entries, column: SortColumn.passRate, ascending: true);
      expect(entries.map((e) => e.model).first, 'A');
      expect(entries.map((e) => e.model).skip(1), ['C', 'B', 'D']);
    });

    test('keeps missing values last in both directions', () {
      final missing = _entry('Missing');
      for (final ascending in [true, false]) {
        final entries = [missing, a, c];
        sortEntries(entries, column: SortColumn.avgScore, ascending: ascending);
        expect(entries.last, missing);
      }
    });
  });

  group('agentFamilyOf', () {
    test('drops a trailing version', () {
      expect(agentFamilyOf('claude-code 2.1.306'), 'claude-code');
      expect(agentFamilyOf('antigravity-cli 1.5.17'), 'antigravity-cli');
      expect(agentFamilyOf('codex v0.163.0'), 'codex');
    });

    test('keeps an agent without a version', () {
      expect(agentFamilyOf('Antigravity'), 'Antigravity');
    });
  });

  group('agentFamilyLabel', () {
    test('title-cases words and capitalizes acronyms', () {
      expect(agentFamilyLabel('antigravity-cli'), 'Antigravity CLI');
      expect(agentFamilyLabel('claude-code'), 'Claude Code');
      expect(agentFamilyLabel('codex'), 'Codex');
    });
  });
}

/// An entry whose baseline run has only the given metrics.
BenchComparisonEntry _entry(
  String model, {
  double? passAtK,
  double? passRate,
  double? avgScore,
}) {
  final run = BenchModelRun.fromJson({
    'agentId': 'agent',
    'agent': 'agent 1.0.0',
    'modelId': model.toLowerCase(),
    'model': model,
    'modelProvider': 'google',
    'reasoningEffort': 'high',
    'variant': 'baseline',
    'startedAt': '2026-11-10T00:00:00Z',
    'completedAt': '2026-11-10T01:00:00Z',
    'metrics': {
      'totalTasks': 1,
      'passedTaskCount': 0,
      'passAtKTaskCount': 0,
      'passRate': passRate,
      'passAtKRate': passAtK,
      'avgScore': avgScore,
    },
    'tasks': const <Object?>[],
  });
  return BenchComparisonEntry.fromRuns([run]).single;
}
