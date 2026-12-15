---
title: Flutter Bench
layout: flutterbench
subtitle: >-
  This tool measures how effectively AI coding agents and models
  create applications using Flutter and Dart.
description: >-
  Measuring how effectively AI coding agents and models
  build Flutter and Dart applications.
---

<FlutterBenchPage>

<MetricLegend title="Metric definitions and formulas">

<MetricDefinition icon="percent" title="Pass@K (%)">

Percentage of tasks where at least one trial passed.
The leaderboard is sorted by this column by default,
with ties broken by Pass^K.

</MetricDefinition>

<MetricDefinition icon="percent" title="Pass^K (%)">

Percentage of tasks where every trial passed.
A trial passes when its Outcome is `1.0`, regardless of Quality,
so a passed trial can have a Result Score below `1.0`.

</MetricDefinition>

<MetricDefinition icon="trending_up" title="Average Result Score (%)">

Mean Result Score across all tasks,
computed as `Outcome (65%) + Quality (35%)`,
shown with its 95% confidence interval (± 95% CI).

</MetricDefinition>

<MetricDefinition icon="token" title="Avg Total Tokens">

Average token usage to run the full benchmark once,
calculated as the sum of each task's mean tokens across its trials.

</MetricDefinition>

<MetricDefinition icon="attach_money" title="Avg Total Cost">

Average USD cost to run the full benchmark once,
calculated as the sum of each task's mean cost across its trials.
Shows `—` when pricing isn't available for a model.

</MetricDefinition>

</MetricLegend>

<div class="bench-methodology-card">

## Methodology

Flutter Bench evaluates AI coding agents across realistic
Flutter and Dart development workflows.
The benchmark covers tasks ranging from targeted fixes
to building a complete app.
Each task runs multiple independent times
to ensure statistical repeatability.
We grade solutions with a combination of code-based verification suites,
rubric-guided LLM evaluation, and human-verified golden references,
producing an overall Result Score weighted by functional Outcome (65%)
and Quality (35%).

[Read the complete methodology guide →](/flutterbench/methodology)

</div>

</FlutterBenchPage>
