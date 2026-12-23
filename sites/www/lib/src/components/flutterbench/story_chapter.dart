// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/material_symbols.dart';

/// One chapter of a long-form Flutter Bench page,
/// such as the Insights page.
///
/// Each chapter has an anchored `h2` heading,
/// optionally with an icon tile beside it.
///
/// Used from Markdown as:
///
/// ```md
/// <StoryChapter title="Overview" icon="info" tone="lavender">
///
/// Markdown content...
///
/// </StoryChapter>
/// ```
///
/// The [icon] is a Material Symbols name, resolved on the server,
/// so an unknown name fails the build.
/// The [tone] sets the tile color: `teal` (the default), `lavender`,
/// or `cream`.
class StoryChapter extends StatelessComponent {
  const StoryChapter({
    required this.title,
    this.icon,
    this.tone,
    this.anchorId,
    this.child,
    super.key,
  });

  /// Creates a [StoryChapter] from Markdown element attributes.
  ///
  /// Attribute names are lowercased by the Markdown parser.
  static StoryChapter fromAttrs(
    Map<String, String> attrs,
    Component? child,
  ) => StoryChapter(
    title: attrs['title'] ?? '',
    icon: attrs['icon'],
    tone: attrs['tone'],
    anchorId: attrs['id'],
    child: child,
  );

  /// The chapter heading text.
  final String title;

  /// The Material Symbols icon name shown beside the heading,
  /// such as `info`.
  final String? icon;

  /// The icon tile's color: `teal`, `lavender`, or `cream`.
  final String? tone;

  /// The heading's `id`, defaulting to a slug of [title].
  final String? anchorId;

  /// The chapter's body content.
  final Component? child;

  @override
  Component build(BuildContext context) {
    final headingId = anchorId ?? _slugify(title);
    return section(classes: 'story-chapter', [
      div(classes: 'chapter-header-group', [
        if (icon case final icon?)
          span(classes: 'chapter-icon tone-${tone ?? 'teal'}', [
            Icon(MaterialSymbols.byName(icon)),
          ]),
        div(classes: 'header-wrapper', [
          h2(id: headingId, [.text(title)]),
          a(
            // With `<base href="/">`, fragment links need the page URL
            // to stay on the page.
            href: '${context.page.url}#$headingId',
            classes: 'heading-link',
            // Matches the heading links `site_shared` adds to Markdown.
            attributes: {'aria-label': "Link to '$title' section"},
            const [.text('#')],
          ),
        ]),
      ]),
      if (child case final child?) div(classes: 'chapter-content', [child]),
    ]);
  }
}

String _slugify(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9\s-]'), '')
    .trim()
    .replaceAll(RegExp(r'\s+'), '-');
