---
title: "Introducing Flutter Bench"
description: >-
  AI benchmarks for writing Dart and Flutter code.
publishDate: 2026-12-10
author:
 - mariam_hasnany
 - kenzieschmoll
 - ericwindmill
coverImage:
  alt: ""
  url: images/blogheader.webp
category: deep-dive
layout: blog
---

Today, we're introducing [Flutter Bench](/flutterbench), a benchmark for
evaluating how well AI coding agents build, debug, and maintain Flutter and Dart
applications. You can explore the live leaderboard, dataset overview, and
methodology details on the [Flutter Bench site](/flutterbench).

The data we collect will guide future decisions across the Flutter and Dart
ecosystem, including our tooling, documentation, packages, and even the SDK
itself. For Flutter developers—and anyone curious about building with Flutter in
the agentic era—Flutter Bench answers the questions you're already asking: Which
models and agents write the best Flutter code? Which ones do it with the fewest
tokens and lowest cost? And where do agents still fall short building real-world
apps?

## **What are evals?**

If you haven't worked with evals before, an eval is an automated test for an AI
system that can be run repeatedly without real users in the loop.

Think of it like `flutter test`. When you write a unit or widget test, you know
the pattern: you pass in an input, run your code, and check the output with
`expect()`. An eval follows the same structure: you give an AI coding agent a
prompt and a project workspace, let it do the work, and run a grader to score
the result.

The difference is that AI coding agents are non-deterministic. Instead of
asserting something exact like `2 + 2 == 4`, we ask agents to complete realistic
development tasks and grade fuzzier questions like, "Does this feature actually
work?" and "Is this idiomatic Dart code?"

## **Why care about evals?**

Evals serve the same goal the Flutter team has always pursued: building the best
toolkit for creating great UIs. Developer experience has always been one of
Flutter's greatest strengths. As that definition expands to include agentic
coding, evals give us an objective way to measure progress and focus on
providing the best developer experience.

We built Flutter Bench with two main goals in mind:

* **Find knowledge gaps and close them:** Our top priority can be summed up
  simply: **find bad numbers**. There is little value in celebrating tasks that
  agents already do well. Surfacing where models struggle gives us concrete,
  actionable signals for what to build next—whether that's better AI skills, CLI
  and MCP tools, clearer docs, or feedback we can share directly with model
  teams to improve future releases.
* **Inform developers with real data:** You shouldn't have to guess which agents
  and models deliver the best Flutter and Dart experience. Flutter Bench gives
  you transparent, side-by-side results across quality, reliability, token
  usage, and cost on realistic tasks.

## **How Flutter Bench works**

Our evaluation system combines three core components:

* **A harness** to run agents in realistic, repeatable environments.
* **A dataset** of real-world Flutter and Dart tasks.
* **Scorers** to grade both functional correctness and code quality.

You can dive into the full technical specification on our [methodology
page](/flutterbench/methodology). Here's a high-level look at how each piece
works and the design choices behind it.

### **Why the dataset and scorers stay closed source**

Flutter is open source, so keeping Flutter Bench's dataset and grading code
private isn't a decision we take lightly. We're keeping the tasks, graders, and
golden reference solutions private for two main reasons:

* **Benchmark integrity:** If tasks, graders, or reference solutions are public,
  models can train on them or memorize the answers. Keeping them private
  prevents benchmark contamination so a high score reflects genuine Flutter
  capability rather than recall.
* **Quality and scale:** Every task requires ongoing maintenance as Flutter,
  Dart, and packages evolve, and running full multi-trial evaluations across
  frontier models requires significant compute. Keeping the suite tightly
  curated ensures every task stays accurate and reliable.

Everything about *how* we evaluate stays open: we publish our methodology, our
canonical Critical User Journeys (CUJs), and high-level descriptions of every
task on [flutter.dev/flutterbench](/flutterbench).

### **The harness: Harbor and Kaggle**

We author our evaluation tasks using [Harbor](https://harborframework.com/), an
open-source framework designed for containerized agent evaluations. Harbor
provides isolated and reproducible testing environments, and allows us to mirror
a developer's setup inside Docker containers. Its language-agnostic verification
lets us write and maintain scoring logic directly in Dart alongside the rest of
our codebase.

To run these evaluations at scale across frontier models, we execute them on
[Kaggle](https://www.kaggle.com/). Kaggle provides the hosted infrastructure
necessary for large-scale evaluation runs, and access to GPUs. Kaggle also
provides a community, and we've published our performance results directly on
[Kaggle's benchmarking platform](https://www.kaggle.com/benchmarks/flutter-dev/flutter-bench/leaderboard)
as well as on [flutter.dev](/flutterbench).

For launch, we evaluate three major frontier model families across the CLI
coding agents Flutter developers use most:

* **Antigravity CLI** with the Gemini 4 family of models
* **Claude Code** with the Claude 5 family of models
* **Codex** with the GPT-6 family models

### **Task design**

For this initial launch, we are publishing **baseline** results—evaluating each
model and agent without specialized Flutter and Dart AI skills or MCP tools
loaded. Establishing a clean baseline first lets us see exactly where raw models
succeed or struggle, so we can build targeted AI tools to close those gaps and
measure the lift in future updates.

Our dataset contains 14 tasks, covering different aspects of Dart and Flutter
development, from debugging layout overflow bugs, to integrating with third
party services like Firebase and [Genkit](https://github.com/genkit-ai/genkit-dart),
to writing full Flutter apps from scratch.

Two principles guide how we design every task:

* **Evals are integration tests, not unit tests.** A task doesn't test one
  isolated API in a vacuum. Our state management task, for example, doesn't just
  check that a provider is wired up—it tests how an agent handles state
  management inside the broader context of a real app and a real feature.
* **Every task answers specific questions.** Together, the dataset is designed
  to answer four core questions:
  * How well do models handle everyday inner-loop Flutter and Dart work in real
    apps?
  * Do models follow current best practices for Flutter and the packages they
    use, or only produce code that runs?
  * Where do models struggle most: understanding an existing codebase, using
    packages, integrating with platforms, or elsewhere?
  * As we add targeted tooling post-launch, do our Dart and Flutter MCP tools
    and agent skills measurably improve results?

Before any task graduates into our core suite, human engineers audit initial
runs to catch false positives and false negatives and tune the graders until the
scores match human judgment.

### **How we score results**

When designing our scoring methodology, our biggest challenge was balancing
functional correctness, code craftsmanship, and execution behavior without
introducing noisy signals.

Each trial is scored on a normalized 0.0 to 1.0 scale via a unified **Result
Score** across two weighted dimensions:

* **Outcome (65%):** Does the app compile, run without errors, pass unit,
  widget, integration, and golden tests, and satisfy the functional and visual
  requirements of the task?
* **Quality (35%):** Does the code meet production engineering standards? We run
  `dart analyze` with strict lints (`flutter_lints`), check architectural health
  with [DCM (Dart Code Metrics)](https://dcm.dev/) to catch dead code, widget
  complexity, and memory leaks, verify project structure, and review adherence
  to modern, idiomatic Dart and [Effective
  Dart](https://dart.dev/effective-dart).

#### **Leaderboard metrics**

On the leaderboard, we aggregate five independent trials per task (K = 5) into
five metrics so you can weigh capability, consistency, and cost together. A
trial counts as a pass only when it earns a perfect 1.0 Outcome Score:

* **Pass@K Rate (%):** The percentage of tasks where *at least one* trial passed
  out of K runs. This measures a model's capability ceiling—whether it can solve
  the task even if it isn't yet consistent.
* **Pass^K (%):** The percentage of tasks where *every* trial passed. This
  measures consistent perfection of the outcome.
* **Average Score (% ± 95% CI):** The mean Result Score (Outcome × 0.65 +
  Quality × 0.35) across all tasks, with a 95% confidence interval (margin of
  error). This separates nearly complete solutions from completely wrong ones,
  showing how close an agent got to a production-ready result.
* **Avg Tokens:** Mean token consumption per benchmark run.
* **Avg Cost:** Estimated USD cost per benchmark run. Most developers don't have
  infinite token budgets, so efficiency matters right alongside accuracy.

Trials that hit an infrastructure error never count as passes and are excluded
from score averages so averages reflect completed runs.

#### **Multi-run reliability**

Because LLMs are non-deterministic, we run every task 5 independent times from a
clean workspace. Five trials give us statistical confidence and let us separate
**capability** (Pass@5—can the model do it at all?) from **consistency**
(Pass^5—can you trust it to do it every time?).

#### **Panel of graders and humans in the loop**

No single grader can verify everything in a Flutter app. Flutter Bench uses a
multi-tiered panel of graders:

* **Code-based deterministic graders:** Our primary source of truth. Fast Dart
  verification scripts run compilers, `flutter test`, `dart analyze`,
  [DCM](https://dcm.dev/) checks, and structural assertions inside the sandboxed
  container.
* **Panel of LLM judges:** For qualitative checks that static tools can't
  verify—like driving the running app to inspect UI behavior, checking
  screenshots, or reviewing idiomatic Dart—we use a **panel of LLM judges**
  across multiple model families rather than relying on a single LLM judge.
  Using a panel reduces single-model bias and variance. Rather than asking a
  judge to invent an arbitrary 0-to-1 score, we use a BINEVAL (binary
  evaluation) rubric: decomposing criteria into concrete yes/no questions and
  aggregating the results into a calibrated score.
* **Humans in the loop:** Expert Flutter and Dart engineers remain the ultimate
  authority. Humans author and review golden reference solutions, calibrate
  automated graders during task audits, and inspect the agent trajectories
  captured in our diagnostic telemetry to perform root-cause analysis when
  models fail.

#### **Diagnostic telemetry**

Alongside the Result Score, we capture rich **diagnostic telemetry** that is
deliberately excluded from pass/fail scoring—including token usage, expected vs.
actual tool calls, failed tool calls, and full agent trajectories. Separating
telemetry from the Result Score avoids penalizing harder tasks that naturally
take more steps, while giving our team the exact data we need to diagnose
failure loops and design better tools, diagnostics, and documentation.

## **Early takeaways**

We ran more than 1,500 graded runs across 14 real-world Flutter tasks. The full
breakdown of every task and what we learned is on the [Flutter Bench
Insights page](/flutterbench/insights). Here are four ways to put those results
to work in your own development today.

**Hand off everyday Flutter work with confidence.** Agents reliably handle core
app work: UI fixes, state management, routing, tests, and even building a new
app from scratch.

**Review closely when your app connects to services or platforms.** Firebase,
authentication, backend endpoints, platform-adaptive UI, and web support were
the hardest tasks in the benchmark. Expect the agent to get you most of the way
there, and check the edge cases yourself.

**Don't trust a single good run.** Agents often solve a task once but not every
time. For important changes, run the task again or check the result against a
clear definition of done.

**Weigh cost and reasoning effort alongside score.** Higher reasoning settings
and bigger budgets didn't consistently produce better results. Check the
[leaderboard](/flutterbench) to compare agent and model setups.

## **What's next**

We're looking at different ways we can get the most out of Flutter Bench in the
future. Our immediate next step is to use these baseline results to close
capability gaps across our Flutter and Dart AI tooling, including the Dart MCP
server, agent skills, and custom agents. Looking ahead, our work is divided into
two buckets:

1. Using Flutter Bench results to inform what gaps we cover with our AI plugins,
   measuring how that tooling improves scores over baseline benchmarks, and
   iterating so every coding agent performs better on all Dart and Flutter
   tasks.
2. Improving and expanding Flutter Bench itself. We plan to expand the task
   dataset to cover more of our CUJ list, add more models and coding agents from
   additional providers, and improve our grading packages as necessary.

## **Explore Flutter Bench**

We built Flutter Bench to move the entire Flutter and Dart ecosystem forward,
and we'd love your input as it evolves. **Explore the results:** Check out the
live leaderboard, dataset, and full methodology on the [Flutter Bench
site](/flutterbench) and on [Kaggle](https://www.kaggle.com/benchmarks/flutter-dev/flutter-bench/leaderboard).

Finally, we'd like to give a big thank you to [CodeMate](https://codemate.com/), who helped us implement Flutter Bench since day one, as well as [Kaggle](https://kaggle.com), the [AndroidBench](https://developer.android.com/bench) team, and [Google DeepMind](https://deepmind.google/) for their help and contributions.
