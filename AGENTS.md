# AGENTS.md

This file provides important project context and guidance to
agentic coding and writing tools when working with them on
content and code in this repository.

## Project overview

This repository contains the source code and content for
the Flutter framework's documentation and marketing websites:

- `docs.flutter.dev`:
  The Flutter framework's documentation website.
- `flutter.dev`:
  Flutter's homepage, marketing website, and blog.

The API docs at `api.flutter.dev` are embedded in the Flutter SDK source
and are maintained in the <https://github.com/flutter/flutter> repository.

The websites are statically built and implemented with
Dart and the [Jaspr](https://jaspr.site) web framework.
For loading content, data, and some assets,
they use [Jaspr Content](https://docs.jaspr.site/content).

### Directory structure

- `sites/`:
  Top-level directory containing each website maintained in this repository.
  - `sites/docs/`:
    The implementation of docs.flutter.dev,
    written in Dart using Jaspr and Jaspr Content.
    - `sites/docs/src/content/`:
      Markdown-based documentation pages.
    - `sites/docs/src/data/`:
      YAML and JSON data files used by the site, such as
      for the sidenav, glossary, and various indices.
    - `sites/docs/src/_includes/`:
      Liquid partial files written in Markdown.
    - `sites/docs/lib/`:
      Dart source code for the site.
    - `sites/docs/firebase.json`:
      Firebase Hosting configuration for docs.flutter.dev.
  - `sites/www/`:
    The implementation of flutter.dev,
    written in Dart using Jaspr and Jaspr Content.
    - `sites/www/content/`:
      Markdown-based marketing pages and structured content.
    - `sites/www/lib/`:
      Dart source code for the site.
    - `sites/www/firebase.json`:
      Firebase Hosting configuration for flutter.dev.
  - `sites/blog_redirects/`:
    Firebase Hosting redirects from legacy `blog.flutter.dev` URLs
    to `flutter.dev/blog`.
- `packages/`:
  Shared Dart packages used across the sites and tooling,
  including `packages/site_shared/` for shared Jaspr components,
  Markdown extensions, and utilities.
- `examples/`:
  A pub workspace containing Dart and Flutter code examples,
  referenced by code excerpts in the docs Markdown files.
- `tool/dash_site/`:
  CLI tool for site development and maintenance.

## Common commands

While working on these sites,
you might need to run these commands:

```bash
# Install or update Dart dependencies:
dart pub get

# Serve a dev server of the site locally:
dart run dash_site --site=docs serve
dart run dash_site --site=www serve

# Build a production version of the site:
dart run dash_site --site=docs build
dart run dash_site --site=www build

# Sync docs code excerpts to Markdown files:
dart run dash_site --site=docs refresh-excerpts

# Check Dart formatting, analysis, and tests (and docs code excerpts):
dart run dash_site check-all

# Convert PNG and JPEG images,
# specified relative to the repository root, to WebP.
# This doesn't update references to them, so do that afterward:
dart run dash_site optimize-images <image paths...>

# Download Material Symbols SVGs and update the generated Dart icon data:
dart run dash_site update-icons

# For visual regression testing, first capture baseline screenshots from main:
dart run dash_site --site=docs visual-diff --from=main
dart run dash_site --site=www visual-diff --from=main

# Compare screenshots of your local changes with the baseline for that site:
dart run dash_site --site=docs visual-diff
dart run dash_site --site=www visual-diff

# Learn what other commands are available:
dart run dash_site --help
```

### Visual regression testing

To run visual regression testing, use `dart run dash_site visual-diff`.
By default, `visual-diff` captures desktop and mobile screenshots in Chrome
and opens a comparison report in your browser.
To check a single page, pass its path to `--route`.
For details about baselines, route sampling, and renderers,
consult the [visual regression testing guide][].

[visual regression testing guide]: packages/visual_diff/README.md

## Content guidelines

### Writing style

Writing should be consistent across the site and follow the
[Google developer documentation style guide](https://developers.google.com/style/).

#### Line breaks

In Markdown files, use [semantic line breaks](https://sembr.org/) and
try to keep each line under 80 characters long.

#### Cross-references and links

Avoid using "see", "see the", or "for more information, see" to introduce
links or references. Prefer action-oriented or descriptive phrasings such as
"refer to", "consult", or "visit" (for example, "To learn about X, visit Y").

## Agent skills

The skills in `.agents/skills/` whose names begin with `site-skills-`
are installed copies of the shared skills in `packages/site_skills/skills/`.
The `dart-lang/site-www` repository also uses these shared skills.

To change one of these skills,
edit the source in `packages/site_skills/skills/`,
then update the installed copies:

```bash
dart run skills@ get --package site_skills --all --agent generic
```

Don't edit the installed copies directly.
To learn more, refer to `packages/site_skills/README.md`.

## Coding guidelines

All Dart code should follow [Effective Dart](https://dart.dev/effective-dart),
unless purposefully not for explanatory or pedagogical purposes.
