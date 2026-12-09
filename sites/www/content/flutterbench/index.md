---
title: Flutter Bench
layout: flutterbench
hasHero: true
description: >-
  Measuring how effectively AI coding agents and models
  build Flutter and Dart applications.
---

<FlutterBenchPage>

<div class="bench-legend-card">

#### Metric definitions and formulas

- **Average Result Score (%)** Mean Result Score across all tasks,
  computed as `Outcome (65%) + Quality (35%)`,
  shown with standard deviation (± SD).
- **Pass^K (%)** Percentage of tasks where every trial passed.
  A trial passes when its Outcome is `1.0`, regardless of Quality,
  so a passed trial can have a Result Score below `1.0`.
- **Pass@K (%)** Percentage of tasks where at least one trial passed.
  The leaderboard is sorted by this column by default.
- **Avg Tokens** Average token usage to run the full benchmark once,
  calculated as the sum of each task's mean tokens across its trials.
- **Avg Cost** Average USD cost to run the full benchmark once,
  calculated as the sum of each task's mean cost across its trials.
  Shows `—` when pricing isn't available for a model.

</div>

</FlutterBenchPage>
