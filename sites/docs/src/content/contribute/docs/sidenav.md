---
title: Sidenav
description: >-
  Learn about adding to and configuring the sidenav of the
  Dart and Flutter documentation site.
sitemap: false
noindex: true
showBreadcrumbs: true
---

:::warning
This document is a work in progress.
:::

The sidenav presents the overall information architecture for the site
and provides developers access to documentation by topic.

The contents of the sidenav are configured in
[YAML][] files in the `/src/data/sidenav/` directory.
Each file in that directory defines a named sidenav,
with the filename (without extension) serving as the key.
Pages select which sidenav to display through the `sidenav` front matter field.
If no sidenav is specified, the `default` sidenav is used.

[YAML]: https://yaml.org/

## Add a page

## Remove a page

## Hide pages unless open

## Icons for top-level sections

To display a Material Symbols icon beside a top-level section title,
set the optional YAML `icon` field to the icon's canonical name.
For example, use `icon: 10k` for the Dart constant `MaterialSymbols.icon_10k`.

The sidenav renders these icons as inline SVGs.
Browse Google's [Material Symbols catalog][] to preview icons.
The quoted keys in the `_byName` map in the site's [supported icon list][]
give the canonical names, except keys ending in `_filled`,
which select an icon's filled variant.

[Material Symbols catalog]: https://fonts.google.com/icons
[supported icon list]: https://raw.githubusercontent.com/flutter/website/main/packages/site_shared/lib/src/icon/material_symbols_data.dart

## Infrastructure
