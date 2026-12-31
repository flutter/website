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
import 'package:site_shared/seo.dart';

import '../components/layout/toc.dart';
import '../utils/active_nav.dart';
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
            article(
              attributes: {
                if (!isNoIndexFlag(pageData['noindex']) &&
                    pageData['sitemap'] != false) ...{
                  'data-pagefind-body': '',
                  'data-pagefind-weight': ?_pagefindWeight(page),
                  'data-pagefind-filter':
                      'section:${switch (activeNavEntry(page.url)) {
                        ActiveNavEntry.home => 'Guides',
                        ActiveNavEntry.learn => 'Learn',
                        ActiveNavEntry.ai => 'AI',
                      }}',
                } else
                  'data-pagefind-ignore': 'all',
              },
              [
                if (!isNoIndexFlag(pageData['noindex']) &&
                    pageData['sitemap'] != false) ...[
                  span(
                    classes: 'site-search-sr-only',
                    attributes: const {'data-pagefind-meta': 'title'},
                    [.text(pageTitle)],
                  ),
                  const span(
                    classes: 'site-search-sr-only',
                    attributes: {'data-pagefind-filter': 'site:Flutter Docs'},
                    [],
                  ),
                ],
                PageHeader(
                  title: pageTitle,
                  description: pageDescription,
                  showBreadcrumbs: showBreadcrumbsFor(page),
                  markdownUrl: _canonicalMarkdownOutput.routeForPage(page),
                ),

                child,
                div(
                  attributes: const {'data-pagefind-ignore': 'all'},
                  [
                    PrevNext(
                      previousPage: PageNavigationEntry.fromData(
                        pageData['prev'],
                      ),
                      nextPage: PageNavigationEntry.fromData(pageData['next']),
                    ),
                    const TrailingContent(
                      productName: 'Flutter',
                      versionKey: 'documentedFlutterVersion',
                      versionConfigPath: 'sites/docs/src/data/site.yml',
                      versionExample: '3.47',
                    ),
                  ],
                ),
              ],
            ),
          ]),
        ],
      ),
    );
  }
}

/// Returns a custom `data-pagefind-weight` value for pages that should rank
/// lower than core documentation (e.g., breaking changes, release notes,
/// or obsolete pages).
String? _pagefindWeight(Page page) {
  if (page.data.page['obsolete'] == true) return '0.1';
  final url = page.url;
  if (url.startsWith('/release/breaking-changes') ||
      url.startsWith('/release/release-notes') ||
      url.startsWith('/tools/devtools/release-notes')) {
    return '0.25';
  }
  if (url == '/resources/glossary' || url == '/resources/glossary/') {
    return '0.35';
  }
  if (activeNavEntry(url) == ActiveNavEntry.learn) return '0.8';
  return null;
}
