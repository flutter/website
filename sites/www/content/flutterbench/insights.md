---
title: "Flutter Bench insights: December 2026"
layout: flutterbench
subtitle: >-
  What we learned from the December 2026 Flutter Bench run,
  and how agents performed on each task.
bodyTags: flutterbench-chapters
description: >-
  Results and analysis from the December 2026 Flutter Bench run,
  including how AI coding agents performed on each task in the dataset.
---

<StoryChapter title="About this run" id="about-run" icon="info" tone="lavender">

Flutter Bench is a collection of 14 tasks.
For this run, we ran each task five times
for each of 22 agent and model setups,
for more than 1,500 graded runs.
Each finished run was scored on whether the app does what the task asked
(Outcome) and how well the code is written (Quality).

This page covers the Flutter Bench run published on December 10, 2026,
which used Flutter 3.50.0-0.1.pre and Dart 3.14.0-315.1.beta.
It explains how to interpret this run's results,
shares what we learned,
and describes how agents performed on each task in the dataset.
To learn how tasks are built, run, and scored,
visit the [methodology](/flutterbench/methodology) page.

</StoryChapter>

<StoryChapter title="Interpreting the data" id="interpreting-data" icon="query_stats">

### A high score doesn't mean a passing run

**Average Result Score** awards partial credit across all attempts,
so models often score well even when they fall short of perfection.
**Pass@K** (passed at least once in five tries)
and **Pass^K** (passed all five tries)
are strict, all-or-nothing checks.

That gap is easy to miss.
On the four hardest tasks—adaptive Material and Cupertino UI,
a Genkit endpoint on Cloud Run, Firebase Authentication,
and Firebase Storage—no setup passed a single attempt,
yet models still averaged 84–86% on Result Score.
Even the top setups passed all five attempts on only 6 of the 14 tasks.
The [task table](#tasks) shows each task's pass rate
and average score side by side.

### Outcome and code quality are scored separately

Each attempt's Result Score blends **Outcome**
(65%—did the code meet every functional requirement?)
with **Quality**
(35%—clean code, static analysis, and Dart and Flutter idioms).

**Pass@K and Pass^K only check Outcome.**
An attempt passes if it meets every functional requirement,
regardless of its Quality score.
As a result, a model can pass while introducing lint issues
(roughly 4 in 10 attempts added new lints,
mostly unused code or minor idioms like `EdgeInsets` constructors),
or write clean code with a high overall score
and still fail because it missed one requirement.

### Weigh cost and reasoning effort alongside score

The top five setups score between 94% and 95%,
a gap of about 1 point.
That's about the same as the difference between
a single setup's repeat runs,
so sorting by score alone won't tell you which option gives the best value.

Higher reasoning settings often multiply cost for little or no gain.
For example, Claude Sonnet 5.5 gained about 3 points at max effort
for almost 10 times the cost,
and passed every attempt on the same number of tasks.
Claude Fable 5.2 scored lower at max effort than at high
while costing about 4 times as much.
On the other hand, the biggest gains, from Gemini 4 Neon and Hydrogen,
came at twice the cost or less.

The following table compares each model's lowest and highest
reasoning effort in this run.

To find the right balance for your workflow and budget,
sort the [leaderboard](/flutterbench) by cost,
or explore the cost and performance chart below it.

</StoryChapter>

<StoryChapter title="What we learned" id="what-we-learned" icon="lightbulb" tone="cream">

### Models handle many everyday Flutter tasks well

State management came closest to being solved:
every setup passed it at least once, and 96% of runs passed.
Building a complete fitness app from a product spec
and adding a test suite each passed in 78% of runs.
Routing and deep links passed in 75% of runs,
and fixing a layout overflow passed in 66%.
Localization and local storage passed in about half of runs
(54% and 47%).

### Models struggle with integrations

Three tasks that rely on outside services had no passing runs:
Firebase Authentication, Firebase Storage,
and a Genkit endpoint on Cloud Run.
Secure token storage and a REST API client
passed in only 1% and 11% of runs.
A pass requires meeting every functional requirement,
and these five tasks still averaged 84–89% on Result Score,
so models got close but missed details.

### Models struggle to adapt apps to new platforms

Adding web support to an existing app passed in 14% of runs.
Adapting an app's UI to Material and Cupertino conventions
had no passing runs.
Both tasks still averaged 86% on Result Score,
so agents got most of the way there
but rarely met every requirement.

</StoryChapter>

<StoryChapter title="Tasks" id="tasks" icon="assignment_turned_in">

The Flutter Bench dataset released on December 10, 2026
includes the following 14 tasks,
sorted by how often agents passed them:

- **Developer intent** summarizes what a developer wants to achieve
  with an agent.
- **Pass rate** is the percentage of all runs, across every setup,
  that passed.
- **Avg score** is the average Result Score across every setup.
- **Status** shows how well today's agents handle the task:
  - **Mostly reliable:** 60% or more of runs passed.
  - **Inconsistent:** 40–59% of runs passed.
    Most setups can solve it, but not on every attempt.
  - **Challenge:** Fewer than 40% of runs passed.
    Agents get close, but rarely meet every requirement.

:::note
To avoid contaminating the benchmark,
we don't publish the full task prompts, starter apps, or graders.
:::

<DatasetTable results />

</StoryChapter>

<StoryChapter title="What we're doing next" id="whats-next" icon="rocket_launch" tone="lavender">

These results show where to focus first:
integrating with external services and adapting apps across platforms.
We'll use them to guide improvements to our tooling, agent skills,
and documentation,
and to share feedback with model providers.
When we publish the next run,
we'll measure whether those improvements closed the gaps.

</StoryChapter>
