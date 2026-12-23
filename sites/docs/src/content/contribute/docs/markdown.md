---
title: Authoring Markdown
shortTitle: Markdown
description: >-
  Learn about the Markdown syntaxes the Dart and Flutter documentation sites
  support and their guidelines for using them.
sitemap: false
noindex: true
showBreadcrumbs: true
---

:::note
This document is a work in progress.
:::

Our sites support writing content in [Markdown][],
with some additions from [GitHub Flavored Markdown][]
as well as other custom syntaxes.

This page outlines the Markdown syntax we support
as well as our style guidelines for authoring Markdown.

[Markdown]: https://commonmark.org/
[GitHub Flavored Markdown]: https://github.github.com/gfm/

## General guidelines

Prefer using Markdown syntax over custom HTML and components.
Raw Markdown is easier to maintain, easier for tools to understand,
and easier to migrate in the future if necessary.

## Code blocks

Don't use Markdown's indented code blocks,
only use fenced code blocks using backticks
and always specify a language. For example:

````markdown
```dart
void main() {
  print('Hello world!');
}
```
````

To learn more about customizing code blocks,
check out the dedicated documentation on [Code blocks][].

[Code blocks]: /contribute/docs/code-blocks

## Asides

Use an aside to draw attention to a short note, tip, or warning.
Start the aside with `:::` followed by the type and an optional title.
End it with `:::` on a line of its own.

```markdown
:::tip Optional custom title
Use a tip to share a shortcut that saves readers time.
:::
```

To explore the available aside types and learn when to use each one,
refer to [Asides][].

[Asides]: /contribute/docs/asides

## Mermaid diagrams

To render flowcharts, sequence diagrams, and other charts within a Markdown file,
use a fenced code block with the `mermaid` language identifier:

````markdown
```mermaid
flowchart LR
    A[Start] --> B(Process)
    B --> C{Decision}
    C -->|Yes| D[Done]
    C -->|No| B
```
````

### Style Mermaid diagrams

Mermaid diagrams are rendered to SVG on the server, once for each theme.
Both variants ship in the page and CSS shows the one matching the site's
current light or dark theme. Diagrams inherit the default
`Google Sans Flex` typography.

#### In-diagram styling (Recommended)

When you need custom colors for specific nodes,
define them directly in the diagram using Mermaid's built-in
[`classDef` and `:::styleName` syntax][]:

```mermaid
flowchart LR
    A:::highlightNode --> B
    classDef highlightNode fill:#f96,stroke:#333,stroke-width:2px;
```

#### SCSS styling

To adjust the global diagram layout, border, or background across the site,
edit [`_mermaid.scss`][]:

```scss
.mermaid-container {
  // Container styling (padding, margins, background, border)

  // Fallback shown only if server rendering the diagram failed
  pre.mermaid {
    // Fallback styles
  }
  
  .mermaid-theme {}

  .mermaid-theme-light {}

  .mermaid-theme-dark {}

  svg {
    // Custom SVG element overrides (requires !important)
  }
}
```

[`classDef` and `:::styleName` syntax]: https://mermaid.js.org/syntax/flowchart.html#styling-and-classes
[`_mermaid.scss`]: https://github.com/flutter/website/blob/main/packages/site_shared/lib/_sass/components/_mermaid.scss
