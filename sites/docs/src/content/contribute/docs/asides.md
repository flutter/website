---
title: Asides
description: >-
  Learn how to choose and write asides in Markdown
  for the Dart and Flutter documentation sites.
sitemap: false
noindex: true
showBreadcrumbs: true
---

An _aside_ draws attention to a short piece of information
that readers might otherwise miss.
You might also know asides as _alerts_ or _callouts_.

## When to use asides

Use asides sparingly so they stand out.
If a detail fits naturally in the surrounding paragraph, leave it there.
Keep prerequisites and required steps in the main instructions.

Place each aside next to the information it relates to.
If an action carries a risk, put the caution or warning before the action.
Explain what can go wrong and how to avoid it.

## Add an aside

To add an aside to a page, follow these steps:

1.  Start a line with `:::` immediately
    followed by the [aside type](#choose-an-aside-type),
    such as `:::note` or `:::tip`.
1.  On the next line, write the body in Markdown.
1.  After the body, add `:::` on its own line to close the aside.

The following example adds a note:

```markdown
:::note
The body can include **formatting**, links, lists, and code blocks.
:::
```

The first line that contains only `:::` closes the aside,
so you can't nest one aside inside another.
If you omit the closing line,
the rest of the page becomes part of the aside.

### Customize an aside's title

Every aside type except `secondary` has a default title and icon.
To provide your own title,
add a space after the type and write a short title in sentence case.
For example:

```markdown
:::tip Preview your changes locally
To preview the Flutter docs as you edit them,
run `dart run dash_site --site=docs serve` from the repository root.
:::
```

:::tip Preview your changes locally
To preview the Flutter docs as you edit them,
run `dart run dash_site --site=docs serve` from the repository root.
:::

Don't repeat the type in the title.
The icon already conveys the type,
including to screen readers.

### Add an aside to a list item

To keep an aside within a list item,
indent each line of the aside to align with the item's text.
The following example adds a note to the first step:

```markdown
1.  Open your project's `pubspec.yaml` file.

    :::note
    This file is in the root directory of your project.
    :::

1.  Add the package to the `dependencies` section.
```

## Choose an aside type

Our sites support the following aside types.
Choose the one that best describes what you want to tell readers:

| Type                            | Use it to                                                      |
|---------------------------------|----------------------------------------------------------------|
| [`note`](#note)                 | Clarify a detail.                                              |
| [`flutter-note`](#flutter-note) | Give Flutter-only instructions in a Dart guide.                |
| [`version-note`](#version-note) | Specify which release added or changed a feature.              |
| [`tip`](#tip)                   | Share an optional shortcut or technique.                       |
| [`recommend`](#recommend)       | Help readers choose between valid approaches.                  |
| [`important`](#important)       | Emphasize a detail readers need but might overlook.            |
| [`experimental`](#experimental) | Identify a feature that's still in development.                |
| [`caution`](#caution)           | Tell readers to proceed carefully to avoid a problem.          |
| [`warning`](#warning)           | Warn about a risk to readers' work, money, security, or users. |
| [`secondary`](#secondary)       | Group related content, without an icon or default title.       |

{:.table .table-striped}

Each example in the following sections shows
the Markdown followed by the resulting aside.

### Add context

Use these types for information that supplements the main text.

<FragmentTarget id="note" />

```markdown
:::note
Use a `note` aside to clarify a detail,
such as why a command's output varies across platforms.
:::
```

:::note
Use a `note` aside to clarify a detail,
such as why a command's output varies across platforms.
:::

<FragmentTarget id="flutter-note" />

```markdown
:::flutter-note
In a Dart guide,
use a `flutter-note` aside for instructions that apply only to Flutter projects,
such as running tests with `flutter test`.
:::
```

:::flutter-note
In a Dart guide,
use a `flutter-note` aside for instructions that apply only to Flutter projects,
such as running tests with `flutter test`.
:::

<FragmentTarget id="version-note" />

```markdown
:::version-note
Use a `version-note` aside to specify which release
introduced a feature or changed its behavior.
:::
```

:::version-note
Use a `version-note` aside to specify which release
introduced a feature or changed its behavior.
:::

### Offer advice

Use these types to help readers work efficiently or choose an approach.

<FragmentTarget id="tip" />

```markdown
:::tip
Use a `tip` aside to share an optional shortcut or technique
that helps readers complete a task.
:::
```

:::tip
Use a `tip` aside to share an optional shortcut or technique
that helps readers complete a task.
:::

<FragmentTarget id="recommend" />

```markdown
:::recommend
Use a `recommend` aside to help readers choose between valid approaches.
Explain which approach you prefer and why.
:::
```

:::recommend
Use a `recommend` aside to help readers choose between valid approaches.
Explain which approach you prefer and why.
:::

### Highlight essential information and risks

Use these types for information that readers shouldn't miss.
Choose between a caution and a warning based on the severity of the problem.

<FragmentTarget id="important" />

```markdown
:::important
Use an `important` aside to emphasize a detail
that readers need but might overlook,
such as a setting that must stay turned on.
:::
```

:::important
Use an `important` aside to emphasize a detail
that readers need but might overlook,
such as a setting that must stay turned on.
:::

<FragmentTarget id="experimental" />

```markdown
:::experimental
Use an `experimental` aside to identify a feature that's still in development.
Describe which parts of the API or behavior might change.
:::
```

:::experimental
Use an `experimental` aside to identify a feature that's still in development.
Describe which parts of the API or behavior might change.
:::

<FragmentTarget id="caution" />

```markdown
:::caution
Use a `caution` aside when readers should proceed carefully
but can recover from a mistake,
such as one that causes a build failure or a crash during development.
:::
```

:::caution
Use a `caution` aside when readers should proceed carefully
but can recover from a mistake,
such as one that causes a build failure or a crash during development.
:::

<FragmentTarget id="warning" />

```markdown
:::warning
Use a `warning` aside for an action that readers shouldn't take or can't undo,
because they could lose work, lose money, create a security risk,
or ship an app that breaks for users.
For example, warn readers not to commit a private key.
:::
```

:::warning
Use a `warning` aside for an action that readers shouldn't take or can't undo,
because they could lose work, lose money, create a security risk,
or ship an app that breaks for users.
For example, warn readers not to commit a private key.
:::

### Group related content

Use this type for neutral content that doesn't fit the other types.

<FragmentTarget id="secondary" />

```markdown
:::secondary
Use a `secondary` aside to group related content,
such as a summary of what a tutorial covers.
This type has no icon or default title.
:::
```

:::secondary
Use a `secondary` aside to group related content,
such as a summary of what a tutorial covers.
This type has no icon or default title.
:::
