// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:collection/collection.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../../material_symbols.dart';
import '../../util.dart';
import 'icon.dart';

/// Breadcrumbs navigation component that follows ARIA guidelines.
///
/// References:
/// - https://www.w3.org/TR/wai-aria-practices/examples/breadcrumb/index.html
class PageBreadcrumbs extends StatelessComponent {
  const PageBreadcrumbs({this.crumbs, super.key});

  final List<BreadcrumbItem>? crumbs;

  @override
  Component build(BuildContext context) {
    final crumbs =
        this.crumbs ?? breadcrumbsForPage(context.pages, context.page);
    if (crumbs == null || crumbs.isEmpty) {
      return const Component.empty();
    }

    return nav(
      classes: 'breadcrumbs',
      attributes: const {
        'aria-label': 'breadcrumb',
        'data-pagefind-ignore': 'all',
      },
      [
        ol(
          classes: 'breadcrumb-list',
          [
            for (var i = 0; i < crumbs.length; i++)
              _BreadcrumbItemComponent(
                crumb: crumbs[i],
                isLast: i == crumbs.length - 1,
              ),
          ],
        ),
      ],
    );
  }
}

/// Extract breadcrumbs from page data.
///
/// Uses page metadata to generate breadcrumb titles with fallbacks:
/// `breadcrumb` > `shortTitle` > `title`.
List<BreadcrumbItem>? breadcrumbsForPage(List<Page> pages, Page page) {
  final pageUrl = page.url;

  // Only show breadcrumbs if the URL isn't empty.
  if (pageUrl.isEmpty || pageUrl == '/') return null;

  final pageBreadcrumb = page.breadcrumb;
  if (pageBreadcrumb == null) {
    return null;
  }

  final segments = pageUrl
      .split('/')
      .where((segment) => segment.isNotEmpty)
      .toList(growable: false);
  if (segments.isEmpty) return null;

  final breadcrumbs = <BreadcrumbItem>[];
  var currentPath = '';

  // Build breadcrumbs for each segment except the current page.
  for (var i = 0; i < segments.length - 1; i++) {
    currentPath += '/${segments[i]}';

    // Try to find the index page for this directory.
    final indexPage = pages.firstWhereOrNull(
      (page) => page.url == currentPath,
    );

    // Skip if no index page found.
    if (indexPage == null) continue;

    if (indexPage.breadcrumb case final indexBreadcrumb?) {
      breadcrumbs.add(
        BreadcrumbItem(
          title: indexBreadcrumb,
          url: indexPage.url,
        ),
      );
    }
  }

  // If there are no parent breadcrumbs and this isn't a top-level doc,
  // don't render the single one.
  if (breadcrumbs.isEmpty && segments.length > 1) {
    return null;
  }

  // Add the current page as the final breadcrumb.
  breadcrumbs.add(
    BreadcrumbItem(
      title: pageBreadcrumb,
      url: pageUrl,
    ),
  );

  return breadcrumbs;
}

extension on Page {
  String? get breadcrumb {
    final pageData = data.page;

    final breadcrumbString =
        pageData['breadcrumb'] ?? pageData['shortTitle'] ?? pageData['title'];
    if (breadcrumbString is! String || breadcrumbString.isEmpty) {
      return null;
    }
    return breadcrumbString;
  }
}

final class BreadcrumbItem {
  const BreadcrumbItem({required this.title, required this.url});

  final String title;
  final String url;
}

/// An individual breadcrumb item that corresponds to one link.
final class _BreadcrumbItemComponent extends StatelessComponent {
  const _BreadcrumbItemComponent({
    required this.crumb,
    required this.isLast,
  });

  final BreadcrumbItem crumb;
  final bool isLast;

  @override
  Component build(BuildContext context) => li(
    classes: [
      'breadcrumb-item',
      if (isLast) 'active',
    ].toClasses,
    attributes: {
      if (isLast) 'aria-current': 'page',
    },
    [
      a(href: crumb.url, [.text(crumb.title)]),
      if (!isLast) const Icon(MaterialSymbols.chevron_right),
    ],
  );
}
