---
title: Code blocks
description: >-
  Learn about Markdown code blocks on the Dart and Flutter documentation sites
  and custom functionality and configurability that they support.
sitemap: false
noindex: true
showBreadcrumbs: true
---

:::warning
This document is a work in progress.
:::

## Title

## Tags

## Line numbers

## Highlight lines

## Highlight spans

## Diffing

## DartPad

To let readers edit and run an example in DartPad,
use `dartpad` as the code block's language.
Include a complete program with a `main()` function.

If you sync the block with a [code excerpt][],
the site uses the dependencies from the example's `pubspec.yaml`.
Edit that file to change the dependencies.

For a block without an excerpt, set the `dependencies` option instead.
Enclose the YAML map in double quotes and
separate each package name from its [package descriptor][] with
a colon and a space.
This example uses Flutter and the `material_ui` package.

````markdown
```dartpad dependencies="{flutter: {sdk: flutter}, material_ui: ^1.11.0}"
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('Hello, Flutter!'))),
    ),
  );
}
```
````

For a Dart program without package dependencies, use `dependencies="{}"`.

[code excerpt]: /contribute/docs/excerpts
[package descriptor]: {{site.dart-site}}/tools/pub/dependencies#package-descriptors
