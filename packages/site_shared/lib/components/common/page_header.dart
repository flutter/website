// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../../markdown.dart';
import '../../seo.dart';
import '../../util.dart';
import 'breadcrumbs.dart';
import 'client/page_header_options.dart';

/// Header block for documentation pages with breadcrumbs, title,
/// description, and page action options.
final class PageHeader extends StatelessComponent {
  const PageHeader({
    super.key,
    required this.title,
    this.description,
    this.wrap = true,
    this.showBreadcrumbs = true,
    this.splitTitleByUnderscores = false,
    this.markdownUrl,
  });

  final String title;
  final String? description;
  final bool wrap;
  final bool showBreadcrumbs;
  final bool splitTitleByUnderscores;
  final String? markdownUrl;

  @override
  Component build(BuildContext context) {
    final page = context.page;
    final sourceInfo = page.sourceInfo;

    return header(
      id: 'site-content-title',
      classes: [if (wrap) 'wrap'].toClasses,
      [
        if (showBreadcrumbs) const PageBreadcrumbs(),
        h1(id: 'document-title', [
          if (splitTitleByUnderscores)
            ...splitByUnderscore(title)
          else
            DashMarkdown(content: title, inline: true),
        ]),
        if (description case final description? when description.isNotEmpty)
          p(
            classes: ['page-description'].toClasses,
            [
              .text(description),
            ],
          ),
        div(
          styles: const Styles(display: Display.contents),
          attributes: const {'data-pagefind-ignore': 'all'},
          [
            PageHeaderOptions(
              title: title,
              markdownUrl: markdownUrl,
              sourceUrl: sourceInfo.sourceUrl,
              issueUrl: sourceInfo.issueUrl,
            ),
          ],
        ),
      ],
    );
  }
}
