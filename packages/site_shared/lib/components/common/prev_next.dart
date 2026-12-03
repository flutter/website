// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../markdown.dart';
import '../../material_symbols.dart';
import '../../src/models/page_navigation_model.dart';
import 'icon.dart';

/// Previous and next page buttons to display at the end of a page
/// in a connected series of pages, such as tutorials or language docs.
final class PrevNext extends StatelessComponent {
  const PrevNext({
    super.key,
    this.previousPage,
    this.nextPage,
    this.markdownTitle = true,
  });

  final PageNavigationEntry? previousPage;
  final PageNavigationEntry? nextPage;
  final bool markdownTitle;

  @override
  Component build(BuildContext context) {
    if (previousPage == null && nextPage == null) {
      return const Component.empty();
    }

    return nav(id: 'site-prev-next', [
      if (previousPage case final previousPage?)
        _PrevNextCard(
          page: previousPage,
          isPrevious: true,
          markdownTitle: markdownTitle,
        ),
      if (nextPage case final nextPage?)
        _PrevNextCard(
          page: nextPage,
          isPrevious: false,
          markdownTitle: markdownTitle,
        ),
    ]);
  }
}

final class _PrevNextCard extends StatelessComponent {
  const _PrevNextCard({
    required this.page,
    required this.isPrevious,
    required this.markdownTitle,
  });

  final PageNavigationEntry page;
  final bool isPrevious;
  final bool markdownTitle;

  @override
  Component build(BuildContext context) {
    final classes = isPrevious ? 'prev' : 'next';
    final subtitle = isPrevious ? 'Previous' : 'Next';
    final ariaLabel = isPrevious ? 'Previous page: ' : 'Next page: ';

    return a(classes: classes, href: page.url, [
      if (isPrevious) const Icon(MaterialSymbols.chevron_left),
      div([
        span(
          classes: 'prev-next-subtitle',
          attributes: {'aria-label': ariaLabel},
          [.text(subtitle)],
        ),
        span(classes: 'prev-next-title', [
          if (markdownTitle)
            DashMarkdown(inline: true, content: page.title)
          else
            .text(page.title),
        ]),
      ]),
      if (!isPrevious) const Icon(MaterialSymbols.chevron_right),
    ]);
  }
}
