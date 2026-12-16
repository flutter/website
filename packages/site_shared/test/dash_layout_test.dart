// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:jaspr/server.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/layouts.dart';
import 'package:test/test.dart';

final class _TestDashLayout extends DashLayout {
  const _TestDashLayout({
    this.supportsDarkMode = true,
    this.includeSkipToMain = true,
    this.omitDefaultTwitterImage = false,
    this.defaultBodyClasses = const [],
  });

  @override
  String get name => 'test';

  @override
  String get siteHost => 'example.dev';

  @override
  String get iconUrl => '/icon.png';

  @override
  String get iconUrlApple => '/apple.png';

  @override
  String get twitterSiteTag => '@example';

  @override
  String get twitterDefaultImageUrl => '/default-share.png';

  @override
  String get tagManagerId => 'GTM-TEST';

  @override
  final bool supportsDarkMode;

  @override
  final bool includeSkipToMain;

  @override
  final bool omitDefaultTwitterImage;

  @override
  final List<String> defaultBodyClasses;

  @override
  Component buildBody(Page page, Component child) => child;
}

Page _createPage({Map<String, Object?> pageData = const {}}) => Page(
  path: 'sample.md',
  url: '/sample',
  content: '',
  initialData: {
    'page': {'title': 'Sample Page', ...pageData},
    'site': const {'url': 'https://example.dev', 'title': 'Example'},
  },
  config: const PageConfig(),
  loader: MemoryLoader(pages: const []),
);

void main() {
  setUpAll(() {
    if (!Jaspr.isInitialized) {
      Jaspr.initializeApp();
    }
  });

  group('DashLayout.buildHead', () {
    test(
      'ignores empty image frontmatter and respects omitDefaultTwitterImage',
      () async {
        final page = _createPage(pageData: {'image': ''});

        final withDefaultHead = const _TestDashLayout(
          omitDefaultTwitterImage: false,
        ).buildHead(page).toList();
        final withoutDefaultHead = const _TestDashLayout(
          omitDefaultTwitterImage: true,
        ).buildHead(page).toList();

        final withDefaultHtml = utf8.decode(
          (await renderComponent(
            Component.fragment(withDefaultHead),
          )).body,
        );
        final withoutDefaultHtml = utf8.decode(
          (await renderComponent(
            Component.fragment(withoutDefaultHead),
          )).body,
        );

        expect(withDefaultHtml, contains('content="summary"'));
        expect(withDefaultHtml, contains('name="twitter:image"'));
        expect(withoutDefaultHtml, contains('content="summary"'));
        expect(withoutDefaultHtml, isNot(contains('name="twitter:image"')));
      },
    );
  });

  group('DashLayout.buildLayout', () {
    test('merges defaultBodyClasses and page bodyClass', () async {
      final page = _createPage(pageData: {'bodyClass': 'custom-page'});
      const layout = _TestDashLayout(defaultBodyClasses: ['layout-tag']);
      final rendered = utf8.decode(
        (await renderComponent(
          layout.buildLayout(page, const Component.text('body')),
        )).body,
      );

      expect(rendered, contains('class="custom-page layout-tag"'));
      expect(rendered, contains('#site-content-title'));
    });

    test(
      'honors supportsDarkMode: false and includeSkipToMain: false',
      () async {
        final page = _createPage();
        const layout = _TestDashLayout(
          supportsDarkMode: false,
          includeSkipToMain: false,
        );
        final rendered = utf8.decode(
          (await renderComponent(
            layout.buildLayout(page, const Component.text('body')),
          )).body,
        );

        expect(rendered, isNot(contains('storedTheme')));
        expect(rendered, isNot(contains('Skip to main content')));
      },
    );
  });
}
