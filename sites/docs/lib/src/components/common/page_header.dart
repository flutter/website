// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/common/breadcrumbs.dart';
import 'package:site_shared/components/common/client/page_header_options.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/util.dart';

import '../../utils/page_source_info.dart';

final class PageHeader extends StatelessComponent {
  const PageHeader({
    super.key,
    required this.title,
    this.description,
    this.wrap = true,
    this.showBreadcrumbs = true,
  });

  final String title;
  final String? description;
  final bool wrap;
  final bool showBreadcrumbs;

  static final CanonicalMarkdownOutput _canonicalMarkdownOutput =
      CanonicalMarkdownOutput();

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
          DashMarkdown(content: title, inline: true),
        ]),
        if (description case final description? when description.isNotEmpty)
          p(
            classes: ['page-description'].toClasses,
            [
              .text(description),
            ],
          ),
        PageHeaderOptions(
          title: title,
          markdownUrl: _canonicalMarkdownOutput.routeForPage(page),
          sourceUrl: sourceInfo.sourceUrl,
          issueUrl: sourceInfo.issueUrl,
        ),
      ],
    );
  }
}
