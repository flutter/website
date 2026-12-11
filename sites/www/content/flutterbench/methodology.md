---
title: Flutter Bench methodology
layout: flutterbench
subtitle: >-
  This tool measures how effectively AI coding agents and models
  create applications using Flutter and Dart.
bodyTags: flutterbench-chapters flutterbench-methodology
description: >-
  Technical methodology and evaluation specification for Flutter Bench,
  measuring AI coding agent capability across Flutter and Dart applications.
---

<StoryChapter title="Overview and goals" id="overview-goals" icon="target">

As AI coding agents and LLMs take on more day-to-day software engineering work,
measuring how well they perform on multi-platform app development
has become essential for Flutter.
Flutter Bench provides an objective, repeatable standard for measuring
how effectively AI coding agents build, refactor, and debug
Dart and Flutter applications.

### Core questions answered

Flutter Bench is designed to answer three questions:

- **Functional correctness:** Can the agent produce code that
  compiles without errors, runs cleanly,
  and satisfies real user acceptance criteria
  across mobile, web, and desktop form factors?
- **Architectural fidelity and code quality:** Does the generated code follow
  idiomatic Flutter and Dart conventions
  ([Effective Dart](https://dart.dev/effective-dart)
  and sound state/architecture patterns),
  or does it leave behind lint warnings, memory leaks, dead code,
  and brittle workarounds?
- **Reliability and efficiency:** Can the agent solve the task _consistently_
  across multiple independent runs, and at what token and dollar cost?

### How to use these results

Flutter Bench is built for comparing agents and models _within_ Flutter Bench—not
for drawing apples-to-apples comparisons against benchmarks for other frameworks
or other benchmark datasets.
Task scope, prompt specificity, container environments, and grading rubrics
all differ across benchmarks,
and those choices directly affect both pass rates and token counts.

</StoryChapter>

<StoryChapter title="Dataset design" id="dataset-design" icon="design_services" tone="cream">

The fundamental unit of a test in Flutter Bench is the task.
Every task derives from Flutter's canonical Critical User Journeys (CUJs)—the
real workflows developers perform every day.
Domain experts across the Dart and Flutter teams review tasks
grounded in production Flutter development.

:::note Working in the open
Publishing our task prompts, starter repositories, graders,
or golden reference solutions would contaminate the benchmark
and allow models to memorize answers.
Instead, we publish our complete methodology, our canonical list of CUJs,
and high-level summaries of every task.
:::

### Critical User Journeys (CUJs)

Each CUJ defines three things:

- A Flutter developer persona
  (such as an app developer, plugin developer, or full-stack developer).
- A high-level goal.
- The sequential steps required to reach that goal.

CUJs and evaluation tasks don't map strictly one-to-one.
The CUJ list acts as our coverage map to make sure
core developer workflows are represented.
In some cases, multiple CUJs combine into a single task;
our most ambitious tasks span many CUJs at once.
You can review the full list on the
[Flutter and Dart CUJ page](https://docs.flutter.dev/ai/flutter-bench/cujs).

### Tasks

Our launch suite includes [14 tasks](/flutterbench/insights#tasks)
that cover a broad spectrum
of real-world software engineering challenges—ranging from focused,
specific requests inside an existing codebase
to larger, open-ended application development projects.

<TaskSpectrum />

On one end of the spectrum, we have targeted app modifications:
Substantial, realistic requests to add or change features
within existing Flutter or Dart applications—such as fixing layout overflows, adapting an app for Material and Cupertino,
managing state with `provider`, adding localization,
integrating Firebase Authentication or Storage,
adding deep links with `go_router`, or bringing a mobile app to the web.
These tasks are focused in scope,
but still represent multi-step, production-grade work
that goes well beyond single-turn benchmarks.

On the other end of that spectrum,
our biggest task covers end-to-end application development:
Building a complete Flutter application end-to-end
from a product specification over many turns,
evaluating project structure, architecture, UI, and data layers together.

### Task design principles

Two design principles shape every task in the dataset:

- **Evals are integration tests, not unit tests.**
  We don't test isolated API trivia in a vacuum.
  Our state management task, for example,
  doesn't just check that a provider is wired up—it tests
  how the agent integrates state management into a working multi-screen app
  without breaking existing behavior.
- **Prompts mirror real developers.**
  Task instructions are written the way developers actually talk to
  coding agents—concise, goal-oriented requests
  rather than heavily engineered prompts optimized for benchmarks.

The following table shows two example tasks from the dataset.
To browse all 14 tasks and how agents performed on them,
visit the [Insights](/flutterbench/insights#tasks) page.

<DatasetTable limit="2" />

### Task lifecycle and human audit

Not unlike most software, new tasks move through two stages,
development and production, before appearing on the public leaderboard.
To eliminate grading noise, every task undergoes a human engineering audit
before graduating into the core suite.

Human reviewers inspect initial trial runs
and classify each result into one of four outcomes:

<AuditGrid>

<AuditOutcome title="Working as intended (Pass)" icon="check_circle" status="pass" badge="Accurate">

The agent solved the task and the graders scored it accurately.

</AuditOutcome>

<AuditOutcome title="Working as intended (Fail)" icon="flag" status="fail" badge="Valid signal">

The agent genuinely failed and the graders caught it.
These failures highlight real gaps for future tooling, docs,
or model improvements.

</AuditOutcome>

<AuditOutcome title="False positive" icon="gpp_maybe" status="false-positive" badge="Tighten grader">

The graders passed a flawed solution.
Engineers tighten the verification suite until it catches the failure.

</AuditOutcome>

<AuditOutcome title="False negative" icon="tune" status="false-negative" badge="Calibrate grader">

The agent produced a valid solution that the graders penalized unfairly.
Engineers calibrate the graders and re-audit.

</AuditOutcome>

</AuditGrid>

No task graduates to the published Flutter Bench suite
until all false positives and false negatives are resolved.

### Task implementation

We author all tasks using [Harbor](https://harborframework.com/),
an open-source framework for containerized agent evaluations.

Each Harbor task is self-contained and follows a standard structure:

<FileTree>

- my-task/
  - task.toml Task metadata and Harbor configuration
  - instruction.md Natural-language prompt passed to the agent
  - environment/
    - Dockerfile Containerized Dart/Flutter SDK and starter app
  - tests/
    - graders.dart Outcome and Quality graders for this task
    - pubspec.yaml Dependency on our internal Dart eval scoring package
    - test.sh Runs verification and writes reward.json (0.0–1.0)

</FileTree>

</StoryChapter>

<StoryChapter title="Evaluation harness and execution" id="evaluation-harness-execution" icon="terminal">

Running agentic coding evals reliably requires isolating untrusted code
execution, standardizing toolchains, and capturing full execution telemetry.

### Harbor and Kaggle

[Harbor](https://harborframework.com/) is the framework
that we use to author and run tasks,
and we execute those tasks at scale on [Kaggle](https://www.kaggle.com/).

Harbor gives us isolated and containerized execution environments
that we configure to mirror real developer workspaces,
and because Harbor is language-agnostic,
we write and maintain our verification and scoring package in Dart.

To run these evaluations at scale across frontier models,
we execute them on Kaggle.
Kaggle provides the hosted infrastructure necessary
for large-scale evaluation runs, and access to GPUs.
Kaggle also provides a community,
and we've published our performance results directly on
[Kaggle's benchmarking platform](https://www.kaggle.com/benchmarks/flutter-dev/flutter-bench/leaderboard) as well as on flutter.dev.

### Execution environment

For our initial launch, tasks run in sandboxed Linux Docker containers
pre-configured with the pinned Flutter and Dart SDK versions for that snapshot,
along with the Android build toolchain and Chrome for web verification.
Each leaderboard snapshot records the exact Flutter and Dart SDK versions used.

### Models, agent harnesses, and configurations

An AI coding agent's performance depends on both the underlying model
and the runtime harness wrapping it:

<p class="formula">Agent = Model + Harness</p>

Different agents use different system prompts, context budgets,
and tool-loading strategies, so the same model can succeed in one harness
and struggle in another.

We evaluate frontier models inside the CLI coding harnesses
Flutter developers use most:

- **Antigravity CLI:** Gemini model family
- **Claude Code:** Claude model family
- **Codex:** GPT model family

</StoryChapter>

<StoryChapter title="Grading and scoring design" id="grading-scoring-design" icon="bar_chart">

We quickly learned that grading an eval is the hardest part of writing evals.
A pass/fail binary alone hides too much signal:
it treats a solution that works except for one lint warning
the same as code that doesn't compile.
At the same time, noisy process metrics can distort
whether an agent actually solved the developer's problem.

### Two-dimension Result Score

Each completed trial is scored on a normalized 0.0 to 1.0 scale
via a unified **Result Score** written to Harbor's `reward.json`:

<p class="formula">Result Score = (Outcome × 0.65) + (Quality × 0.35)</p>

<ScoreDimensions weights="Outcome:65:outcome,Quality:35:quality">

<DimensionCard title="1. Outcome" icon="check_circle" category="outcome" badge="65% weight">

Measures whether the application compiles, runs cleanly,
and fulfills every functional and visual requirement of the task.

</DimensionCard>

<DimensionCard title="2. Quality" icon="code" category="quality" badge="35% weight">

Measures whether the generated code meets production-grade
Dart and Flutter engineering standards.

</DimensionCard>

</ScoreDimensions>

We also collect diagnostic telemetry on factors that may or may not matter
to a developer, depending on context, like execution smoothness and retry loops.
For example, should an agent be penalized because it had to retry many times?
That depends entirely on how the user feels about quality versus resources spent.
We capture these critical execution signals as ungraded diagnostics
rather than forcing them into the primary Result Score.

### Outcome graders (65%)

Outcome combines deterministic execution checks
with interactive app verification.
If the application fails to compile or crashes on launch,
functional scoring is heavily penalized.

| Grader | Type | What it verifies |
| :--- | :--- | :--- |
| **Build & Run** | `Code-based` | Binary gate: runs `flutter build` / `flutter run` (or Dart compilation) to confirm zero compile errors and a clean launch. |
| **Testing** | `Code-based` | Executes unit, widget, and integration tests via `flutter test` or `dart test`, scoring the ratio of passing tests to affected tests. |
| **Outcome Heuristics** | `Code-based` or `LLM-based` | Task-specific micro-checks confirming required deliverables (for example, adding a required package dependency or implementing a target endpoint). |
| **Functional & Visual Verification** | `LLM-based` | Drives the running app via [Marionette](https://pub.dev/packages/marionette_flutter), captures screenshots, monitors for runtime errors, and answers concrete yes/no questions about UI behavior and visual layout. |

### Quality graders (35%)

Quality verifies that working code is also clean, idiomatic,
and maintainable—not a brittle workaround.

| Grader | Type | What it verifies |
| :--- | :--- | :--- |
| **Static Analysis** | `Code-based` | Runs `dart analyze` / `flutter analyze` with strict rules from `package:flutter_lints`, `package:dart_flutter_team_lints`, and targeted rules such as `unawaited_futures`. Errors yield `0.0`; warnings and unique infos deduct incrementally. |
| **DCM (Dart Code Metrics)** | `Code-based` | Runs a curated, non-stylistic suite of [DCM](https://dcm.dev/) checks (`dcm analyze`, `dcm check-code-duplication`, `dcm check-unused-code`, `dcm check-unused-files`, `dcm check-dependencies`, `dcm check-parameters`, and `dcm analyze-assets`) to deterministically catch dead code, duplicated code, unused dependencies, likely logic bugs, and common Flutter lifecycle mistakes such as undisposed instances and listeners that are never removed. |
| **Structural Validation** | `Code-based` | Checks expected project conventions: `pubspec.yaml` exists, any platform folders the task requires are present, top-level directories use the singular form (`test`, `integration_test`, `example`), and every test suite is named `_test.dart` so the runner picks it up. |
| **Quality Heuristics** | `Code-based` or `LLM-based` | Checks task-specific engineering practices, such as using recommended packages, modern language features, or appropriate code abstraction. |
| **Idiomatic Review** | `LLM-based` | An LLM judge panel answers task-specific yes/no questions about how the solution is built, such as whether it uses the relevant package's APIs correctly, manages lifecycles properly, and keeps a sensible structure. |

:::note Grader weight normalization
Not every task invokes every grader—for example,
a pure Dart backend task doesn't run LLM-driven visual checks.
Within each dimension, active grader weights are normalized
so Outcome and Quality each score from `0.0` to `1.0`.
:::

### Grader architecture: The panel of graders

Three complementary verification tiers assign and calibrate grades:

<ScoreDimensions>

<DimensionCard title="Code-based deterministic graders" icon="terminal" category="outcome" badge="Tier 1 · Deterministic">

Fast Dart verification scripts run compilers, test suites, static analysis,
DCM checks, and structural assertions inside the sandboxed container.

</DimensionCard>

<DimensionCard title="Panel of LLM judges (with BINEVAL)" icon="groups" category="accent" badge="Tier 2 · Multi-model">

For qualitative checks static tools cannot verify—such as visual fidelity,
interactive UI flows, and idiomatic review for best practices—we use
a **panel of LLM judges** spanning multiple model families
rather than a single LLM judge.
Using a panel reduces single-model bias and variance.
Instead of asking a judge to invent an uncalibrated floating-point score,
we use **BINEVAL** (binary evaluation):
decomposing each rubric into concrete yes/no questions
and aggregating the ratio of passing checks into a calibrated `0.0` to `1.0` score.

</DimensionCard>

<DimensionCard title="Human graders" icon="verified_user" category="quality" badge="Tier 3 · Authority">

Expert Dart and Flutter engineers author and verify golden reference solutions,
calibrate automated graders during task audits,
and inspect captured execution trajectories for root-cause analysis
when models fail.

</DimensionCard>

</ScoreDimensions>

### Diagnostic telemetry

Alongside the Result Score, we collect diagnostic telemetry
that is deliberately excluded from pass/fail scoring:

* **Token usage**: Total input and output tokens consumed per run.
* **Tool usage**: Expected versus actual tool calls, plus failed tool invocations (such as invalid arguments or nonexistent commands).
* **Execution trajectories**: Full agent step logs reviewed by engineers during root-cause audits.

Keeping telemetry separate from the Result Score ensures we don't unfairly
penalize harder tasks that legitimately require more steps,
while giving our team concrete signals to improve MCP tool schemas,
skill instructions, and compiler error messages.

### Multi-run reliability: Why 5 trials?

Because LLMs are non-deterministic,
a single run only tells you what happened once.
We run each task **5 independent times** (`K = 5`),
each from a clean containerized workspace.
Running five trials gives us statistical confidence and lets us separate
**capability** (can the model solve this at all?)
from **consistency** (can a developer trust it to solve this reliably?).

### Leaderboard rollup metrics

The leaderboard aggregates task-level trials into five headline metrics:

| Metric | Notation | Definition |
| :--- | :--- | :--- |
| **Pass@K Rate (%)** | `pass@K` | Percentage of tasks where _at least one_ trial passed with a perfect Outcome score (`1.0`) across K trials. Measures capability ceiling. Default leaderboard sort, with ties broken by Pass^K. |
| **Pass^K (%)** | `pass^K` | Percentage of tasks where _every_ trial passed with a perfect Outcome score (`1.0`). Measures strict, repeatable consistency. |
| **Average Score (%)** | `± 95% CI` | Mean Result Score across all tasks (`(Outcome × 0.65) + (Quality × 0.35)`), shown with its 95% confidence interval. |
| **Avg Total Tokens** | `—` | Average token usage to run the full benchmark once: the sum of each task's mean tokens across its trials. |
| **Avg Total Cost** | `USD` | Average estimated API cost to run the full benchmark once, at public token rates (shown as `—` when pricing isn't available). |

A trial passes only when its Outcome Score is **1.0**.
Pass^K and Pass@K depend on trial count:
fewer trials make Pass^K easier to hit and Pass@K harder.

### Timed-out and errored trials

A trial that hits an infrastructure error never counts as a pass.
Errored trials are excluded from a task's average Outcome, Quality,
and Result Score so averages reflect only trials that ran to completion.

### Interpreting Result Scores

When reading the results of a specific task,
we think about the score as falling into one of five conceptual buckets.
This isn't a cleanly defined system (other than the top and bottom buckets),
because the score is determined by so many factors.
Rather, this is a rough set of rules that we use to take stock of the results.
To learn what each task asks for and how agents performed on it,
visit the [Insights](/flutterbench/insights) page.

<ResultScale>

<ScaleBand title="Perfect success" score="1.00" level="perfect">

Compiles, passes all functional and visual checks,
passes static analysis and DCM cleanly,
and follows idiomatic Dart/Flutter conventions.

</ScaleBand>

<ScaleBand title="Functional with minor flaws" level="minor">

Feature works and tests pass,
but leaves minor lints, DCM findings, or slightly unidiomatic patterns.

</ScaleBand>

<ScaleBand title="Partial success" level="partial">

Core functionality partially works,
but some tests fail or code quality issues are significant.

</ScaleBand>

<ScaleBand title="Poor implementation" level="poor">

Major functional failures, compilation issues, or ignored task constraints.

</ScaleBand>

<ScaleBand title="Total failure" score="0.00" level="failure">

Fails to compile or produces no working solution.

</ScaleBand>

</ResultScale>

</StoryChapter>

<StoryChapter title="Limitations and caveats" id="limitations-caveats" icon="warning" tone="lavender">

Flutter Bench provides a standardized, repeatable view
of agent performance on Flutter and Dart,
but keep these caveats in mind when interpreting results:

- **Dataset contamination:** Foundation models are trained on massive
  public code corpora.
  While Flutter Bench's prompts, starter apps, and graders are private,
  foundational Flutter APIs (such as `StatefulWidget` or `AnimationController`)
  are ubiquitous in public training data.
- **Cost and token variance:** Inference pricing changes frequently
  and varies with prompt caching and vendor tiers.
  Reported costs cover the agent's own model usage only (not grading),
  and are estimates recorded at the time of each run rather than billed amounts.
- **Synthetic boundary conditions:** Real-world engineering involves
  ambiguous product requirements, shifting priorities,
  and messy legacy technical debt.
  Flutter Bench tasks use realistic but self-contained specifications.
- **Platform-specific runtime nuances:** Initial snapshots run in
  Linux Docker containers with Android and Chrome tooling.
  Hardware-specific native behavior—such as iOS Metal shaders, Xcode signing,
  or Android NDK edge cases—isn't evaluated on physical mobile device farms.
- **Cross-benchmark comparisons:** Headline numbers like Pass^K and
  Average Score reflect Flutter Bench's specific tasks
  and strict `1.0` pass bar,
  and shouldn't be compared directly against scores from benchmarks
  for other ecosystems.

<div class="methodology-cta-card">

Explore live model scores and task-level breakdowns.

<div class="cta-links">
  <a href="/flutterbench" class="cta-primary">Flutter Bench leaderboard →</a>
  <a href="/flutterbench/insights" class="cta-secondary">Read the insights</a>
</div>

</div>

</StoryChapter>
