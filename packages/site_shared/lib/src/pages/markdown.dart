// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/server.dart';
import 'package:jaspr_content/jaspr_content.dart';

/// Outputs a secondary Markdown file at the canonical page URL with a `.md`
/// suffix.
final class CanonicalMarkdownOutput extends MarkdownOutput {
  CanonicalMarkdownOutput({
    super.createHeader = createMarkdownHeader,
    this.createBody,
  });

  /// Optional override to produce custom Markdown body content for a [Page].
  ///
  /// When `null` or when returning `null`, falls back to `page.content`.
  final String? Function(Page page)? createBody;

  /// Returns the secondary Markdown route for [page], if one is generated.
  String? routeForPage(Page page) {
    if (pattern.matchAsPrefix(page.path) == null) return null;
    return createRoute(page.url);
  }

  @override
  String createRoute(String route) {
    // Keep Markdown URLs absolute and avoid a `/.md` suffix.
    final absoluteRoute = route.startsWith('/') ? route : '/$route';
    final normalizedRoute = absoluteRoute.endsWith('/')
        ? absoluteRoute.substring(0, absoluteRoute.length - 1)
        : absoluteRoute;
    return normalizedRoute.isEmpty ? '/index.md' : '$normalizedRoute.md';
  }

  @override
  Component build(Page page) {
    final customBody = createBody?.call(page);
    if (customBody == null) {
      return super.build(page);
    }

    return Builder(
      builder: (context) {
        final pageContent = StringBuffer();
        if (createHeader case final createHeader?) {
          pageContent.writeln(createHeader(page));
        }
        pageContent.writeln(customBody);

        context.setHeader('Content-Type', 'text/markdown; charset=utf-8');
        context.setStatusCode(200, responseBody: pageContent.toString());
        return const Component.empty();
      },
    );
  }
}

/// Default Markdown header generator using page `title` and `description`.
String createMarkdownHeader(Page page) {
  final header = StringBuffer();
  if (page.data.page['title'] case final String title when title.isNotEmpty) {
    header.writeln('# $title');

    if (page.data.page['description'] case final String description
        when description.isNotEmpty) {
      header.writeln();
      header.writeln('> $description');
    }
  }

  return header.toString();
}
