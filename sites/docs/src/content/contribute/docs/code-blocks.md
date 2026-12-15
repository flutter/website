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

Use a `dartpad` block for a complete Dart or Flutter program that
fits in one file, includes `main()`, and runs in a browser.
Readers can edit the code and select **Run** to start the example.
Use a `dart` block for partial snippets or examples that need
additional project files, local assets, or unsupported platform features.

### Declare dependencies

Set the `dependencies` option on every `dartpad` block,
even if you sync the code with a [code excerpt][].
The site uses this option to generate the DartPad project's `pubspec.yaml`.
When you change an example's dependencies,
update the option on each affected block by hand.

Write the dependencies as a YAML map enclosed in double quotes.
Separate each package name from its [package descriptor][]
with a colon and a space.
For a Dart program without package dependencies, use `dependencies="{}"`.

For Flutter examples, include `flutter: {sdk: flutter}` and
each package the example imports, such as `material_ui` or `cupertino_ui`.
The following example uses `material_ui` to display a greeting.

````markdown
```dartpad title="Display a greeting with Flutter" dependencies="{flutter: {sdk: flutter}, material_ui: ^1.11.0}"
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

### Customize the embedded DartPad

You can also set these options on the opening line of the code block.

`title`
: Give each example a distinct, descriptive title so
  screen reader users can distinguish the examples on a page.
  The default is `Runnable Flutter example`.

`height`
: Set the height in pixels with a positive whole number,
  such as `height="520"`.
  The default is 400 pixels.

`theme`
: Set the initial theme to `light` (the default) or `dark`.
  Use `theme="auto"` to let DartPad choose the theme.

[code excerpt]: /contribute/docs/excerpts
[package descriptor]: {{site.dart-site}}/tools/pub/dependencies#package-descriptors
