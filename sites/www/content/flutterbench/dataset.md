---
title: Flutter Bench dataset
layout: flutterbench
subtitle: >-
  This tool measures how effectively AI coding agents and models
  create applications using Flutter and Dart.
bodyTags: flutterbench-chapters
description: >-
  The tasks in the Flutter Bench dataset,
  including what each task asks for and what it evaluates.
---

<StoryChapter title="About the dataset" id="about-dataset" icon="info" tone="lavender">

The Flutter Bench dataset is a set of tasks that reflect
the everyday work of Flutter and Dart developers.
Each task starts from a realistic app
and asks an AI coding agent to complete one job,
the way a developer would ask it to in their own project.

The dataset includes two kinds of tasks:

- **Short-horizon tasks** implement a single feature.
  Each one emulates a one-shot request a developer would make
  in an existing app: add a feature, fix a bug, write tests,
  localize the UI, or add a platform.
- **Long-horizon tasks** implement a whole project.
  Each one emulates building a complete app from a product spec,
  or delivering a full milestone in an existing app, over many turns.

Together, the tasks help answer these questions:

- How well do models handle everyday Flutter and Dart work in real apps?
- Do models follow current best practices for Flutter
  and the packages they use, or only produce code that runs?
- Do the Dart and Flutter MCP tools and agent skills improve results?
- Where do models struggle most: understanding an existing codebase,
  using packages, integrating with platforms, or testing?

</StoryChapter>

<StoryChapter title="Tasks" id="tasks" icon="assignment_turned_in">

For each task, **developer intent** summarizes
what a developer wants to achieve with an agent,
and **evaluates** describes, at a high level,
what the task judges the agent on.

The dataset includes the following 14 tasks.

:::note
To avoid contaminating the benchmark,
we don't publish the full task prompts, starter apps, or graders.
:::

<DatasetTable />

</StoryChapter>
