// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/common/page_header.dart';
import 'package:site_shared/components/layout/trailing_content.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/navigation.dart';

import '../components/layout/toc.dart';
import 'flutter_layout.dart';

/// The Jaspr Content layout to use for normal docs pages,
/// adding elements such as breadcrumbs, TOC, and prev/next cards.
class DocLayout extends FlutterDocsLayout {
  const DocLayout();

  static final CanonicalMarkdownOutput _canonicalMarkdownOutput =
      CanonicalMarkdownOutput();

  @override
  String get name => 'docs';

  @override
  ({Set<String> prerender, Set<String> prefetch}) speculationUrls(Page page) {
    // On the homepage, prefetch pages commonly navigated to,
    // such as entries from the top navigation menu.
    if (page.path == 'index.md') {
      return (
        prerender: const {},
        prefetch: const {
          '/learn/pathway',
          '/ai/get-started',
        },
      );
    }

    final pageData = page.data.page;
    return (
      prerender: {?PageNavigationEntry.urlFromData(pageData['next'])},
      prefetch: {?PageNavigationEntry.urlFromData(pageData['prev'])},
    );
  }

  @override
  Component buildBody(Page page, Component child) {
    final pageData = page.data.page;

    final pageTitle = pageData['title'] as String;
    final pageDescription = (pageData['description'] as String?)?.trim();
    final navigationData = page.navigationData;

    return super.buildBody(
      page,
      .fragment(
        [
          if (navigationData
              case null || PageNavigationData(toc: null, pageEntries: []))
            const Document.body(attributes: {'data-toc': 'false'})
          else
            div(
              id: 'site-subheader',
              classes: navigationData.pageEntries.isNotEmpty
                  ? 'show-always'
                  : null,
              [
                PageNavBar(navigationData),
              ],
            ),
          ?buildBanner(page),
          div(classes: 'after-leading-content', [
            if (navigationData case PageNavigationData(
              toc: final toc?,
              pageEntries: [],
            ))
              aside(id: 'side-menu', [
                DashTableOfContents(toc),
              ]),
            article([
              PageHeader(
                title: pageTitle,
                description: pageDescription,
                showBreadcrumbs: showBreadcrumbsFor(page),
                markdownUrl: _canonicalMarkdownOutput.routeForPage(page),
              ),

              child,
              PrevNext(
                previousPage: PageNavigationEntry.fromData(pageData['prev']),
                nextPage: PageNavigationEntry.fromData(pageData['next']),
              ),
              const TrailingContent(
                productName: 'Flutter',
                versionKey: 'documentedFlutterVersion',
                versionConfigPath: 'sites/docs/src/data/site.yml',
                versionExample: '3.47',
              ),
            ]),
          ]),
        ],
      ),
    );
  }
}
