// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/layout/banner.dart' show BannerContent;
import 'package:site_shared/layouts.dart';
import 'package:site_shared/seo.dart';

import '../components/layout/banner.dart';
import '../components/layout/footer.dart';
import '../components/layout/header.dart';
import '../components/pages/consultants_cookie_snack.dart';
import '../utils/asset_utils.dart';
import '../utils/data_utils.dart';

/// Base layout for pages on `flutter.dev`.
class DefaultLayout extends DashLayout {
  const DefaultLayout();

  @override
  Pattern get name => 'default';

  @override
  String get siteHost => 'flutter.dev';

  @override
  String get iconUrl => '/images/favicon.png';

  @override
  String get iconUrlApple => '/images/favicon.png';

  @override
  String get twitterSiteTag => '@flutterdev';

  @override
  String get twitterDefaultImageUrl => '/images/flutter-logo-sharing.png';

  @override
  String get tagManagerId => 'GTM-ND4LWWZ';

  /// CSS classes to include on the document `<body>` element by default.
  List<String> get defaultBodyTags => const [];

  @override
  List<String> get defaultBodyClasses => defaultBodyTags;

  @override
  bool get supportsDarkMode => false;

  @override
  bool get includeSkipToMain => false;

  @override
  bool get includeGtmNoscript => false;

  @override
  bool get omitDefaultTwitterImage => true;

  @override
  String get cookieNotificationCategory => '2A';

  @override
  String? get googleSiteVerification =>
      'HFqxhSbf9YA_0rBglNLzDiWnrHiK_w4cqDh2YD2GEY4';

  /// Additional font stylesheet URLs required by this layout.
  List<String> get additionalFontUrls => const [];

  @override
  List<String> get fontUrls => [
    'https://fonts.googleapis.com/css2?family=Google+Sans+Flex:opsz,wght@6..120,400..700&family=Google+Sans+Code:ital,wght@0,400..700;1,400..700&display=swap',
    ...additionalFontUrls,
  ];

  @override
  String get stylesUrl => '/main.css';

  @override
  String resolveAssetUrl(BuildContext context, String url) =>
      context.asset(url);

  @override
  Component buildLayout(Page page, Component child) {
    final pageData = page.data.page;
    final title = (pageData['title'] as String?)?.trim() ?? '';
    final description = (pageData['description'] as String?)?.trim() ?? '';

    if (title.isEmpty) {
      throw Exception('Page at ${page.path} can\'t have an empty title.');
    }
    if (description.isEmpty) {
      throw Exception('Page at ${page.path} can\'t have an empty description.');
    }
    if (pageData['socialImage'] case final Object socialImage
        when socialImage is! String || socialImage.isEmpty) {
      throw Exception(
        'Page at ${page.path} has an invalid "socialImage". '
        'Must be a non-empty string if provided.',
      );
    }

    return super.buildLayout(page, child);
  }

  @override
  Component buildBody(Page page, Component child) {
    return Builder(
      builder: (context) {
        final banner = context.decodeJsonObject(
          'banner',
          BannerContent.fromMap,
        );

        final pageData = page.data.page;
        final title = (pageData['title'] as String?)?.trim() ?? '';
        final noIndex = isNoIndexFlag(pageData['noindex']);

        return .fragment([
          Header(
            pageUrl: page.url,
            supportsDarkMode: supportsDarkMode,
            contrastLogoSrc: context.asset('/images/flutter-logo-white.svg'),
            defaultLogoSrc: context.asset('/images/flutter-logo.svg'),
            darkLogoSrc: context.asset('/images/flutter-logo-dark.svg'),
            banner: Banner(banner: banner),
          ),
          div(
            styles: const Styles(display: Display.contents),
            attributes: {
              if (!noIndex && pageData['sitemap'] != false) ...{
                'data-pagefind-body': '',
                'data-pagefind-weight': ?_pagefindWeight(page.url),
                'data-pagefind-filter':
                    'section:${_pagefindSiteCategory(page.url)}',
              } else
                'data-pagefind-ignore': 'all',
            },
            [
              if (!noIndex && pageData['sitemap'] != false) ...[
                span(
                  classes: 'site-search-sr-only',
                  attributes: const {'data-pagefind-meta': 'title'},
                  [.text(title)],
                ),
                span(
                  classes: 'site-search-sr-only',
                  attributes: {
                    'data-pagefind-filter':
                        'site:${_pagefindCrossSiteCategory(page.url)}',
                  },
                  const [],
                ),
              ],
              child,
            ],
          ),
          const Footer(),
          if (page.url.contains('consultants')) const ConsultantsCookieSnack(),
        ]);
      },
    );
  }
}

String _pagefindSiteCategory(String url) {
  if (url.startsWith('/blog')) return 'Blog';
  if (url.startsWith('/showcase')) return 'Showcase';
  return 'Flutter';
}

String _pagefindCrossSiteCategory(String url) {
  if (url.startsWith('/blog')) return 'Flutter Blog';
  return 'Flutter';
}

String? _pagefindWeight(String url) {
  if (url == '/blog' ||
      url == '/blog/' ||
      url == '/showcase' ||
      url == '/showcase/') {
    return '0.25';
  }
  if (url.startsWith('/blog/')) return '0.7';
  if (url.startsWith('/showcase/')) return '0.6';
  return null;
}
