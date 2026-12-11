// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:flutter_website/src/models/content/flutter_bench.dart';
import 'package:flutter_website/src/utils/bench_insights.dart';
import 'package:test/test.dart';

void main() {
  group('TaskStatus.fromPassRate', () {
    test('uses inclusive lower thresholds', () {
      expect(TaskStatus.fromPassRate(1), TaskStatus.reliable);
      expect(TaskStatus.fromPassRate(0.6), TaskStatus.reliable);
      expect(TaskStatus.fromPassRate(0.59), TaskStatus.inconsistent);
      expect(TaskStatus.fromPassRate(0.4), TaskStatus.inconsistent);
      expect(TaskStatus.fromPassRate(0.39), TaskStatus.challenge);
      expect(TaskStatus.fromPassRate(0), TaskStatus.challenge);
    });
  });

  group('TaskSummary.fromRuns', () {
    test('combines trials and scores across runs', () {
      final summaries = TaskSummary.fromRuns([
        _run(
          model: 'a',
          tasks: [_task('t1', passed: 5, score: 1), _task('t2', score: 0.8)],
        ),
        _run(
          model: 'b',
          tasks: [_task('t1', passed: 1, score: 0.9), _task('t2', score: 0.6)],
        ),
      ]);

      final t1 = summaries['t1']!;
      expect(t1.passedTrials, 6);
      expect(t1.totalTrials, 10);
      expect(t1.passRate, closeTo(0.6, 1e-9));
      expect(t1.averageScore, closeTo(0.95, 1e-9));
      expect(t1.status, TaskStatus.reliable);

      final t2 = summaries['t2']!;
      expect(t2.passRate, 0);
      expect(t2.averageScore, closeTo(0.7, 1e-9));
      expect(t2.status, TaskStatus.challenge);
    });

    test('counts errored trials as not passing', () {
      final summary = TaskSummary.fromRuns([
        _run(
          model: 'a',
          tasks: [_task('t1', passed: 2, trials: 4, errored: 1)],
        ),
      ])['t1']!;

      expect(summary.totalTrials, 5);
      expect(summary.passRate, closeTo(0.4, 1e-9));
    });
  });
}

/// A run of [model] whose single task costs [cost], unless [tasks] is given.
BenchModelRun _run({
  required String model,
  String agent = 'codex 1.0',
  String effort = 'high',
  double score = 0.9,
  double? cost = 1,
  int passedTasks = 0,
  List<Map<String, Object?>>? tasks,
}) => BenchModelRun.fromJson({
  'agentId': '$agent-$model-$effort',
  'agent': agent,
  'modelId': model,
  'model': model,
  'modelProvider': 'openai',
  'reasoningEffort': effort,
  'variant': 'baseline',
  'startedAt': null,
  'completedAt': null,
  'metrics': {
    'totalTasks': 1,
    'passedTaskCount': passedTasks,
    'passAtKTaskCount': passedTasks,
    'avgScore': score,
  },
  'tasks': tasks ?? [_task('t1', score: score, cost: cost)],
});

/// A task with [trials] scored trials, [passed] of which passed,
/// plus [errored] trials that errored.
Map<String, Object?> _task(
  String id, {
  int passed = 0,
  int trials = 5,
  int errored = 0,
  double score = 0.9,
  double? cost = 1,
}) => {
  'id': id,
  'name': id,
  'category': 'short_horizon',
  'metrics': {
    'resultScore': score,
    'outcome': score,
    'quality': score,
    'passedTrialCount': passed,
    'passedAnyTrial': passed > 0,
    'passedAllTrials': passed == trials,
    'meanTokens': 1000,
    'meanCost': cost,
  },
  'trials': [
    for (var i = 0; i < trials + errored; i++)
      {
        'trialIndex': i + 1,
        'outcome': i < trials ? (i < passed ? 1.0 : 0.5) : null,
        'quality': i < trials ? 0.8 : null,
        'tokens': 1000,
        'cost': cost,
        'status': i < passed
            ? 'passed'
            : i < trials
            ? 'failed'
            : 'errored',
      },
  ],
};
