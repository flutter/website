---
title: Widget catalog
description: A catalog of some of Flutter's rich set of widgets.
shortTitle: Widgets
showToc: false
---

Create beautiful apps faster with Flutter's collection of visual, structural,
platform, and interactive widgets. In addition to browsing widgets by category,
you can also see all the widgets in the [widget index][].

## Design systems

The style-neutral [`widgets`][] library ships with the Flutter SDK.
Two UI design packages ([`material_ui`][] and [`cupertino_ui`][]) are
built on top of `widgets` and are available on [pub.dev]({{site.pub}}),
the package repository for Dart and Flutter.

[`cupertino_ui`]: {{site.pub}}/packages/cupertino_ui
[`material_ui`]: {{site.pub}}/packages/material_ui
[`widgets`]: {{site.api}}/flutter/widgets/

<div class="card-grid">
  <Card title="Cupertino" link="/ui/widgets/cupertino" outlined="true" filled="false">
    Beautiful and high-fidelity widgets that align with
    Apple's Human Interface Guidelines for iOS and macOS.
  </Card>
  <Card title="Material design" link="/ui/widgets/material" outlined="true" filled="false">
    Visual, behavioral, and motion-rich widgets implementing
    the Material 3 design specification.
  </Card>
</div>

You can find more design systems created by the Flutter community on pub.dev.
For example, the Windows-inspired [fluent_ui][],
macOS-inspired [macos_ui][],
and the Ubuntu-inspired [yaru][] widgets.

[fluent_ui]: {{site.pub-pkg}}/fluent_ui
[macos_ui]: {{site.pub-pkg}}/macos_ui
[yaru]: {{site.pub-pkg}}/yaru

## Base widgets

Base widgets support a range of common rendering options
like input, layout, and text.

<WidgetCatalogCategories />

Combine `StreamBuilder` with `ListView.builder` to display streaming data
in a scrollable list.
For an end-to-end example that streams a collection from
Cloud Firestore into a list, check out the
[Persist data with Cloud Firestore][] recipe.

[Persist data with Cloud Firestore]: /cookbook/persistence/firestore

## Widget of the Week

100+ short, 1-minute explainer videos to
help you quickly get started with Flutter widgets.

<div class="card-grid wide">
  <div class="card wrapped-card outlined-card">
    <div class="card-content">
      <YouTubeEmbed id="D0xwcz2IqAY" title="CupertinoRadio - Flutter widget of the week"></YouTubeEmbed>
    </div>
  </div>
  <div class="card wrapped-card outlined-card">
    <div class="card-content">
      <YouTubeEmbed id="5H-WvH5O29I" title="CupertinoSheetRoute - Flutter widget of the week"></YouTubeEmbed>
    </div>
  </div>
  <div class="card wrapped-card outlined-card">
    <div class="card-content">
      <YouTubeEmbed id="esnBf6V4C34" title="CupertinoSlidingSegmentedControl - Flutter widget of the week"></YouTubeEmbed>
    </div>
  </div>
  <div class="card wrapped-card outlined-card">
    <div class="card-content">
      <YouTubeEmbed id="ua54JU7k1Us" title="CupertinoCheckbox - Flutter widget of the week"></YouTubeEmbed>
    </div>
  </div>
  <div class="card wrapped-card outlined-card">
    <div class="card-content">
      <YouTubeEmbed id="24tg_N4sdMQ" title="CupertinoSwitch - Flutter widget of the week"></YouTubeEmbed>
    </div>
  </div>
  <div class="card wrapped-card outlined-card">
    <div class="card-content">
      <YouTubeEmbed id="GQ8ajYVF0bo" title="CarouselView - Flutter widget of the week"></YouTubeEmbed>
    </div>
  </div>
</div>

<a class="filled-button" target="_blank" href="{{site.yt.playlist}}PLjxrf2q8roU23XGwz3Km7sQZFTdB996iG">Watch more widget of the week videos</a>

[widget index]: /reference/widgets
