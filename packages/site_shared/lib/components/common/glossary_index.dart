// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../../markdown.dart';
import '../../material_symbols.dart';
import '../../src/models/glossary.dart';
import 'button.dart';
import 'card.dart';
import 'client/glossary_search_section.dart';
import 'client/trigger.dart';

/// A glossary component that displays a
/// searchable list of terms and definitions.
final class GlossaryIndex extends StatelessComponent {
  /// The [introText] used when a constructor doesn't specify one.
  static const String _defaultIntroText =
      'The following are definitions of terms used across the documentation.';

  /// Displays the entries of [glossary].
  const GlossaryIndex(
    Glossary glossary, {
    this.introText = _defaultIntroText,
  }) : _glossary = glossary;

  /// Displays the glossary loaded into the current page's `glossary` data,
  /// such as from a `glossary.yml` data file.
  const GlossaryIndex.fromPageData({this.introText = _defaultIntroText})
    : _glossary = null;

  /// The glossary to display, or `null` to load it from page data.
  final Glossary? _glossary;

  /// Introductory paragraph shown above the search bar.
  final String introText;

  @override
  Component build(BuildContext context) {
    final glossary = _glossary ?? _glossaryFromPageData(context.page);
    return .fragment(
      [
        p([.text(introText)]),
        const GlossarySearchSection(),
        section(id: 'content-search-results', [
          div(classes: 'card-list', [
            for (final entry in glossary.entries) GlossaryCard(entry: entry),
          ]),
        ]),
      ],
    );
  }

  /// Parses the `glossary` entry of [page]'s data into a [Glossary].
  ///
  /// Returns an empty glossary if the entry is missing or isn't a list.
  static Glossary _glossaryFromPageData(Page page) {
    final rawGlossary = page.data['glossary'];
    return Glossary.fromList(
      rawGlossary is List<Object?> ? rawGlossary : const [],
    );
  }
}

/// An expandable card displaying a single [GlossaryEntry].
final class GlossaryCard extends StatelessComponent {
  const GlossaryCard({
    super.key,
    required this.entry,
  });

  final GlossaryEntry entry;

  @override
  Component build(BuildContext context) {
    final cardId = entry.id;
    final contentId = '$cardId-content';

    final partialMatches = [
      entry.term.toLowerCase(),
      ...entry.labels.map((l) => l.toLowerCase()),
    ].join(' ');
    final fullMatches = entry.alternate.map((e) => e.toLowerCase()).join(',');

    return Card.expandable(
      id: cardId,
      outlined: true,
      filled: true,
      additionalClasses: 'glossary-card',
      attributes: {
        'data-partial-matches': partialMatches,
        'data-full-matches': fullMatches,
      },
      initiallyExpanded: false,
      header: [
        h2(classes: 'card-title', [.text(entry.term)]),
        div(classes: 'card-header-buttons', [
          Button(
            href: '#$cardId',
            icon: MaterialSymbols.tag,
            style: ButtonStyle.text,
            classes: const ['share-button'],
            title: 'Link to card',
            attributes: {
              'aria-label': 'Link to ${entry.term} card',
            },
          ),
          Trigger(
            child: Button(
              icon: MaterialSymbols.keyboard_arrow_up,
              style: ButtonStyle.text,
              classes: const ['expand-button'],
              title: 'Expand or collapse card',
              attributes: {
                'aria-controls': contentId,
                'aria-label': 'Expand or collapse ${entry.term} card',
              },
            ),
          ),
        ]),
      ],
      collapsedContent: [
        if (entry.shortDescription.isNotEmpty)
          DashMarkdown(content: entry.shortDescription, inline: true),
      ],
      expandedContent: [
        if (entry.longDescription case final longDescription?)
          DashMarkdown(content: longDescription),

        if (entry.relatedLinks.isNotEmpty)
          div([
            const h3(classes: 'no_toc details-header', [
              .text('Related docs and resources'),
            ]),
            ul(classes: 'resources-list', [
              for (final resource in entry.relatedLinks)
                li([
                  Button(
                    href: resource.link,
                    content: parseMarkdownToHtml(resource.text, inline: true),
                    icon: resource.type.icon,
                    style: ButtonStyle.filled,
                    asRaw: true,
                  ),
                ]),
            ]),
          ]),
      ],
    );
  }
}
