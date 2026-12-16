---
name: write-jaspr
description: >-
  Write, review, or refactor Jaspr components and Jaspr Content pages.
  Use for HTML composition, static rendering, client hydration,
  browser interop, styling, and Markdown component registration.
  Apply alongside the site-skills-write-dart skill for Dart guidance.
---

# Write Jaspr

Both `sites/docs` and `sites/www` use Jaspr and Jaspr Content
to generate HTML at build time.

Author page content and metadata in Markdown and front matter,
and reuse existing components from `packages/site_shared` when they fit.

## Server rendering and client hydration

- **Default to static rendering.**
  Render pages and read `context.page` on the server,
  passing the values a client component needs through its constructor.
  For asynchronous work during rendering,
  use `AsyncStatelessComponent` or `AsyncBuilder`
  from `package:jaspr/server.dart`.
- **Minimize `@client` scope.**
  Prefer native HTML when it already handles the interaction,
  such as `details` and `summary` for disclosures.
  Put `@client` on the root of the smallest subtree that
  needs browser state or Dart event handlers.
  Components it builds hydrate with it.
- **Pass data across the client boundary.**
  Use initializing constructor parameters such as `this.title`.
  Pass JSON primitives, lists, or string-keyed maps of supported values.
  For a custom model, put `@encoder` on a public instance method with
  no arguments and `@decoder` on a public constructor or static method.
  Create event callbacks inside the interactive subtree.
- **Pass static markup as a child.**
  To wrap server-rendered content in an interactive component,
  accept a `Component` child and render it in the initial HTML
  so Jaspr can mount it during hydration.
  That server-rendered child can contain its own `@client` component.
  For an example, consult the shared [`Expandable` component][expandable],
  which uses `.apply()` to toggle a class on its child.
- **Keep browser interop web-safe.**
  Keep server-only imports such as `dart:io` out of client-reachable code.
  In code that also runs during static rendering,
  import `package:universal_web/web.dart` for DOM access and
  `package:universal_web/js_interop.dart` for JavaScript bindings.
  Guard browser API calls with `kIsWeb`, including calls in `initState`.
  The shared [`GlobalEventListener` component][global-listener] manages
  document click, keydown, and scroll subscriptions.
  When subscribing directly with `web.EventStreamProviders`,
  cancel the subscription in `dispose`.

[expandable]: ../../../packages/site_shared/lib/components/common/client/expandable.dart
[global-listener]: ../../../packages/site_shared/lib/components/utils/global_event_listener.dart

## Components and markup

- **Compose small, immutable components.**
  Start with a `StatelessComponent` and
  give it a `const` constructor when possible.
  Extract a private component class when a subtree has its own responsibility.
  Keep mutable UI state in a `StatefulComponent`'s `State`,
  and give reorderable children stable keys so focus and state follow each item.
- **Use typed DOM helpers.**
  Use typed HTML elements from `package:jaspr/dom.dart` and CSS for layout.
  Pass children as a positional list on elements that accept them.
  Use `.text()` for text nodes and `.fragment()`
  for siblings that need no wrapper element.
- **Write semantic, accessible HTML.**
  Use `a` for navigation and `button` for actions.
  Give controls accessible names and preserve visible keyboard focus.
- **Convert existing HTML with the CLI.**
  Run the converter from the target site directory.
  This example converts the navigation in a saved HTML page.

  ```bash
  dart run jaspr_cli:jaspr convert-html --file page.html --query 'nav'
  ```

## Styling

- **Use the site's SCSS.**
  Reuse existing SCSS classes and theme variables in
  `sites/docs/lib/_sass/`, `sites/www/lib/styles/`,
  and `packages/site_shared/lib/_sass/`.
  Don't introduce Jaspr `@css` rules in this repository.
- **Limit inline styles.**
  Reserve `Styles(...)` for values computed at runtime.

## Jaspr Content integration

- **Register Markdown components.**
  Add custom Markdown tags in the target site's `lib/main.server.dart`.
  Use `defineComponent`, `defineComponentWithAttrs`, or
  `defineComponentWithChild` from
  `package:site_shared/components/utils/define_component.dart`
  for straightforward tags,
  and extend `CustomComponent` when you need direct node inspection.
- **Reuse site loaders and layouts.**
  Load structured data through the site's data loaders.
  For typed content models in `sites/www`, follow the [www-data-model skill][].
  Use the site's layouts for elements shared across pages.
- **Regenerate Jaspr options.**
  After changing an `@client` declaration or its constructor,
  build or serve the site to regenerate `lib/main.server.options.dart`
  and `lib/main.client.options.dart`.

[www-data-model skill]: ../www-data-model/SKILL.md

## Verify hydration

Check that the generated HTML contains the expected content before hydration.
Load the page in a browser and test the hydrated control
with both keyboard and pointer input.
Check the browser console for hydration errors.
