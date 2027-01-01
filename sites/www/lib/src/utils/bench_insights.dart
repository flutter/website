// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

/// Cross-run statistics for the Flutter Bench insights page,
/// such as how often each task passed across every setup.
library;

import '../models/content/flutter_bench.dart';

/// How reliably today's agents complete a task,
/// based on the fraction of all its trials that passed.
enum TaskStatus {
  /// At least [reliableThreshold] of trials passed.
  reliable('Mostly reliable'),

  /// At least [inconsistentThreshold] of trials passed,
  /// but less than [reliableThreshold].
  inconsistent('Inconsistent'),

  /// Less than [inconsistentThreshold] of trials passed.
  challenge('Challenge');

  const TaskStatus(this.label);

  /// The label shown for this status.
  final String label;

  /// The lowest pass rate that's [reliable].
  static const reliableThreshold = 0.6;

  /// The lowest pass rate that's [inconsistent].
  static const inconsistentThreshold = 0.4;

  /// Returns the status for a task whose trials passed at [passRate].
  static TaskStatus fromPassRate(double passRate) => switch (passRate) {
    >= reliableThreshold => reliable,
    >= inconsistentThreshold => inconsistent,
    _ => challenge,
  };
}

/// Results for one task, combined across every setup that ran it.
final class TaskSummary {
  const TaskSummary({
    required this.taskId,
    required this.passedTrials,
    required this.totalTrials,
    required this.averageScore,
  });

  /// The task's ID, such as `overflow-bug`.
  final String taskId;

  /// The number of trials, across all setups, that passed.
  final int passedTrials;

  /// The number of trials across all setups,
  /// including trials that errored, which never pass.
  final int totalTrials;

  /// The mean, across setups, of each setup's Result Score for the task.
  final double averageScore;

  /// The fraction of all trials that passed.
  double get passRate => totalTrials == 0 ? 0 : passedTrials / totalTrials;

  /// How reliably agents complete the task.
  TaskStatus get status => TaskStatus.fromPassRate(passRate);

  /// Summarizes each task across [runs], keyed by task ID.
  ///
  /// Runs without results are skipped.
  static Map<String, TaskSummary> fromRuns(Iterable<BenchModelRun> runs) {
    final passed = <String, int>{};
    final total = <String, int>{};
    final scores = <String, List<double>>{};
    for (final run in runs) {
      for (final task in run.tasks) {
        passed.update(
          task.id,
          (count) => count + task.metrics.passedTrialCount,
          ifAbsent: () => task.metrics.passedTrialCount,
        );
        total.update(
          task.id,
          (count) => count + task.trials.length,
          ifAbsent: () => task.trials.length,
        );
        (scores[task.id] ??= []).add(task.metrics.resultScore);
      }
    }
    return {
      for (final MapEntry(key: id, value: taskScores) in scores.entries)
        id: TaskSummary(
          taskId: id,
          passedTrials: passed[id]!,
          totalTrials: total[id]!,
          averageScore: taskScores.reduce((a, b) => a + b) / taskScores.length,
        ),
    };
  }
}
