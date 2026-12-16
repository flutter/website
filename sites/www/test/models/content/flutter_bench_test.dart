// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'dart:convert';

import 'package:flutter_website/src/models/content/flutter_bench.dart';
import 'package:test/test.dart';

void main() {
  group('BenchResults.fromJson', () {
    test('parses the envelope, snapshot, runs, tasks, and trials', () {
      final results = BenchResults.fromJson(_resultsJson());

      expect(results.schemaVersion, '2.0');
      expect(results.snapshot.label, 'Q4 2026');
      expect(results.snapshot.trialsPerTask, 4);
      expect(results.snapshot.scoring.outcomePercent, 65);
      expect(results.snapshot.scoring.qualityPercent, 35);
      expect(results.snapshot.environment.flutterVersion, '3.50.0');

      final [baseline, enhanced] = results.runs;
      expect(baseline.variant, BenchVariant.baseline);
      expect(enhanced.variant, BenchVariant.enhanced);
      expect(enhanced.metrics.passAtKRate, 1.0);
      expect(enhanced.metrics.avgTokens, 1500);
      expect(enhanced.metrics.avgCost, isNull);

      final task = enhanced.tasks.single;
      expect(task.category, TaskCategory.longHorizon);
      expect(task.metrics.resultScore, 0.9);
      expect(task.metrics.meanCost, isNull);

      final errored = task.trials.last;
      expect(errored.status, TrialStatus.errored);
      expect(errored.outcome, isNull);
      expect(errored.quality, isNull);
    });

    test('calculates Pass@1 from tasks when the export omits it', () {
      final [baseline, enhanced] = BenchResults.fromJson(_resultsJson()).runs;

      // Baseline: 0 of 1 trials passed.
      expect(baseline.metrics.passAt1Rate, 0.0);
      // Enhanced: 1 of 2 trials passed. Errored trials count as not passing.
      expect(enhanced.metrics.passAt1Rate, 0.5);
    });

    test('prefers an exported Pass@1 rate', () {
      final json = _resultsJson();
      (_runs(json).first['metrics'] as Map)['passAt1Rate'] = 0.25;
      final results = BenchResults.fromJson(json);
      expect(results.runs.first.metrics.passAt1Rate, 0.25);
    });

    test('throws on an unknown variant', () {
      final json = _resultsJson();
      _runs(json).first['variant'] = 'ai_tooling';
      expect(() => BenchResults.fromJson(json), throwsFormatException);
    });

    test('throws on an unknown trial status', () {
      final json = _resultsJson();
      final task = (_runs(json).first['tasks'] as List).first as Map;
      ((task['trials'] as List).first as Map)['status'] = 'skipped';
      expect(() => BenchResults.fromJson(json), throwsFormatException);
    });

    test('throws when metrics are missing', () {
      final json = _resultsJson();
      _runs(json).first.remove('metrics');
      expect(() => BenchResults.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('throws when reasoningEffort is missing', () {
      final json = _resultsJson();
      _runs(json).first.remove('reasoningEffort');
      expect(() => BenchResults.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('ignores fields the model does not read', () {
      final json = _resultsJson();
      final task = (_runs(json).first['tasks'] as List).first as Map;
      task['version'] = 'v8';
      (task['metrics'] as Map)
        ..['trialCount'] = 1
        ..['keptTrialCount'] = 1
        ..['excludedFromTaskAverage'] = false;
      ((task['trials'] as List).first as Map)
        ..['reward'] = 0.5
        ..['runId'] = 1234
        // Removed from the schema, but older exports still have it.
        ..['durationSeconds'] = 60.0;

      final parsed = BenchResults.fromJson(json).runs.first.tasks.single;
      expect(parsed.metrics.resultScore, 0.5);
      expect(parsed.trials.single.outcome, 0.5);
    });
  });

  group('BenchRunMetrics.passAt1RateOf', () {
    BenchTask task(int passed, int trials) => BenchTask(
      id: 'task-$passed-$trials',
      name: 'Task',
      category: TaskCategory.shortHorizon,
      metrics: BenchTaskMetrics(
        resultScore: 0,
        outcome: 0,
        quality: 0,
        passedTrialCount: passed,
        passedAnyTrial: passed > 0,
        passedAllTrials: passed == trials,
        meanTokens: 0,
        meanCost: null,
      ),
      trials: [
        for (var i = 0; i < trials; i++)
          BenchTrial(
            trialIndex: i + 1,
            outcome: 0,
            quality: 0,
            tokens: 0,
            cost: null,
            status: i < passed ? TrialStatus.passed : TrialStatus.failed,
          ),
      ],
    );

    test('averages each task by its own trial count', () {
      // 3/5 and 1/1 average to 0.8, regardless of trials per task.
      expect(
        BenchRunMetrics.passAt1RateOf([task(3, 5), task(1, 1)]),
        closeTo(0.8, 1e-9),
      );
    });

    test('skips tasks without trials', () {
      expect(BenchRunMetrics.passAt1RateOf([task(2, 4), task(0, 0)]), 0.5);
    });

    test('returns null without trials', () {
      expect(BenchRunMetrics.passAt1RateOf(const []), isNull);
      expect(BenchRunMetrics.passAt1RateOf([task(0, 0)]), isNull);
    });
  });

  group('BenchRunMetrics.totalCostOf', () {
    BenchTask task(double? meanCost) => BenchTask(
      id: 'task-$meanCost',
      name: 'Task',
      category: TaskCategory.shortHorizon,
      metrics: BenchTaskMetrics(
        resultScore: 0,
        outcome: 0,
        quality: 0,
        passedTrialCount: 0,
        passedAnyTrial: false,
        passedAllTrials: false,
        meanTokens: 0,
        meanCost: meanCost,
      ),
      trials: const [],
    );

    test("sums each task's mean cost", () {
      expect(
        BenchRunMetrics.totalCostOf([task(1.5), task(0.25), task(4)]),
        closeTo(5.75, 1e-9),
      );
    });

    test('returns null when any task cost is unavailable', () {
      expect(BenchRunMetrics.totalCostOf([task(1.5), task(null)]), isNull);
    });

    test('returns null without tasks', () {
      expect(BenchRunMetrics.totalCostOf(const []), isNull);
    });
  });

  group('BenchRunMetrics.totalTokensOf', () {
    BenchTask task(int meanTokens) => BenchTask(
      id: 'task-$meanTokens',
      name: 'Task',
      category: TaskCategory.shortHorizon,
      metrics: BenchTaskMetrics(
        resultScore: 0,
        outcome: 0,
        quality: 0,
        passedTrialCount: 0,
        passedAnyTrial: false,
        passedAllTrials: false,
        meanTokens: meanTokens,
        meanCost: null,
      ),
      trials: const [],
    );

    test("sums each task's mean tokens", () {
      expect(
        BenchRunMetrics.totalTokensOf([task(1000), task(250), task(4000)]),
        5250,
      );
    });

    test('returns null without tasks', () {
      expect(BenchRunMetrics.totalTokensOf(const []), isNull);
    });
  });

  group('BenchComparisonEntry', () {
    test('pairs baseline and enhanced runs and computes deltas', () {
      final results = BenchResults.fromJson(_resultsJson());
      final [entry] = BenchComparisonEntry.fromRuns(results.runs);

      expect(entry.agent, 'Antigravity');
      expect(entry.model, 'Gemini 4 Argon');
      expect(entry.reasoningEffort, 'high');
      expect(entry.displayKey, 'Antigravity / Gemini 4 Argon (high)');
      expect(entry.modelProvider, 'Google');
      expect(entry.passRateDelta, 0.0);
      expect(entry.passAtKDelta, 1.0);
      expect(entry.tokensDelta, 500);
      expect(entry.costDelta, isNull, reason: 'enhanced cost is unavailable');
    });

    test('leaves a missing variant null', () {
      final results = BenchResults.fromJson(_resultsJson());
      final [entry] = BenchComparisonEntry.fromRuns([results.runs.first]);

      expect(entry.enhancedRun, isNull);
      expect(entry.enhancedMetrics, isNull);
      expect(entry.passRateDelta, isNull);
    });

    test('keeps reasoning efforts of the same model separate', () {
      final json = _resultsJson();
      final runs = _runs(json);
      final maxEffort =
          jsonDecode(jsonEncode(runs.first)) as Map<String, Object?>
            ..['reasoningEffort'] = 'max';
      runs.add(maxEffort);

      final entries = BenchComparisonEntry.fromRuns(
        BenchResults.fromJson(json).runs,
      );
      expect(entries.map((e) => e.reasoningEffort), ['high', 'max']);
      expect(entries.last.baselineRun, isNotNull);
      expect(entries.last.enhancedRun, isNull);
    });

    test('throws on duplicate runs for the same variant', () {
      final results = BenchResults.fromJson(_resultsJson());
      final run = results.runs.first;
      expect(
        () => BenchComparisonEntry.fromRuns([run, run]),
        throwsFormatException,
      );
    });
  });
}

List<Map<String, Object?>> _runs(Map<String, Object?> json) =>
    (json['runs'] as List).cast<Map<String, Object?>>();

/// A minimal results file with one baseline and one enhanced run.
Map<String, Object?> _resultsJson() =>
    jsonDecode(jsonEncode(_fixture)) as Map<String, Object?>;

const Map<String, Object?> _fixture = {
  'schemaVersion': '2.0',
  'snapshot': {
    'id': '2026-q4',
    'label': 'Q4 2026',
    'generatedAt': '2026-11-10T18:33:12Z',
    'status': 'current',
    'trialsPerTask': 4,
    'scoring': {
      'outcomeWeight': 0.65,
      'qualityWeight': 0.35,
      'passThreshold': 1.0,
    },
    'environment': {
      'flutterVersion': '3.50.0',
      'dartVersion': '3.14.0',
      'suiteVersion': 'dash-evals@abc',
      'harnessVersion': 'harbor@def',
    },
  },
  'runs': [
    {
      'agentId': 'antigravity',
      'agent': 'Antigravity',
      'modelId': 'gemini-4-argon',
      'model': 'Gemini 4 Argon',
      'modelProvider': 'Google',
      'reasoningEffort': 'high',
      'variant': 'baseline',
      'startedAt': '2026-11-10T00:00:00Z',
      'completedAt': '2026-11-10T01:00:00Z',
      'metrics': {
        'totalTasks': 1,
        'passedTaskCount': 0,
        'passAtKTaskCount': 0,
        'passRate': 0.0,
        'passAtKRate': 0.0,
        'avgScore': 0.5,
        'scoreCi95': 0.0,
        'avgOutcome': 0.5,
        'avgQuality': 0.5,
        'avgTokens': 1000.0,
        'avgCost': 1.25,
      },
      'tasks': [
        {
          'id': 'add-web-support',
          'name': 'Add Web Support',
          'category': 'long_horizon',
          'metrics': {
            'resultScore': 0.5,
            'outcome': 0.5,
            'quality': 0.5,
            'passedTrialCount': 0,
            'passedAnyTrial': false,
            'passedAllTrials': false,
            'meanTokens': 1000.0,
            'meanCost': 1.25,
          },
          'trials': [
            {
              'trialIndex': 1,
              'outcome': 0.5,
              'quality': 0.5,
              'tokens': 1000,
              'cost': 1.25,
              'status': 'failed',
            },
          ],
        },
      ],
    },
    {
      'agentId': 'antigravity',
      'agent': 'Antigravity',
      'modelId': 'gemini-4-argon',
      'model': 'Gemini 4 Argon',
      'modelProvider': 'Google',
      'reasoningEffort': 'high',
      'variant': 'enhanced',
      'startedAt': '2026-11-10T00:00:00Z',
      'completedAt': '2026-11-10T01:00:00Z',
      'metrics': {
        'totalTasks': 1,
        'passedTaskCount': 0,
        'passAtKTaskCount': 1,
        'passRate': 0.0,
        'passAtKRate': 1.0,
        'avgScore': 0.9,
        'scoreCi95': 0.0,
        'avgOutcome': 0.9,
        'avgQuality': 0.9,
        'avgTokens': 1500.0,
        'avgCost': null,
      },
      'tasks': [
        {
          'id': 'add-web-support',
          'name': 'Add Web Support',
          'category': 'long_horizon',
          'metrics': {
            'resultScore': 0.9,
            'outcome': 0.9,
            'quality': 0.9,
            'passedTrialCount': 1,
            'passedAnyTrial': true,
            'passedAllTrials': false,
            'meanTokens': 1500.0,
            'meanCost': null,
          },
          'trials': [
            {
              'trialIndex': 1,
              'outcome': 1.0,
              'quality': 0.9,
              'tokens': 1500,
              'cost': null,
              'status': 'passed',
            },
            {
              'trialIndex': 2,
              'outcome': null,
              'quality': null,
              'tokens': 0,
              'cost': null,
              'status': 'errored',
            },
          ],
        },
      ],
    },
  ],
};
