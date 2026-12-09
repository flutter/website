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

<MetricDefinition icon="trending_up" title="Average Result Score (%)">

Mean Result Score across all tasks,
computed as `Outcome (65%) + Quality (35%)`,
shown with standard deviation (± SD).

</MetricDefinition>

<MetricDefinition icon="percent" title="Pass^K (%)">

Percentage of tasks where every trial passed.
A trial passes when its Outcome is `1.0`, regardless of Quality,
so a passed trial can have a Result Score below `1.0`.

</MetricDefinition>

<MetricDefinition icon="percent" title="Pass@K (%)">

Percentage of tasks where at least one trial passed.
The leaderboard is sorted by this column by default,
with ties broken by Pass^K.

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

</FlutterBenchPage>
