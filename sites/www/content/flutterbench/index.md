---
title: FlutterBench
bodyTags: interior flutterbench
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
- **Pass^*K* Rate (%)** Percentage of tasks where every trial passed.
  A trial passes when its Outcome is `1.0`, whatever its Quality.
- **Pass@*K* Rate (%)** Percentage of tasks where at least one trial passed.
  *K* is the number of trials a task ran, which can vary between tasks.
- **Avg Tokens & Cost** Mean token consumption and USD cost per task run.
  Cost shows `—` when pricing isn't available for a model.

</div>

</FlutterBenchPage>
