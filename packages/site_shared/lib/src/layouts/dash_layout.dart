// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../../components/layout/banner.dart';
import '../../util.dart';
import '../utils/cache_busted_build_asset_url.dart';
import '../utils/theme_script.dart';

/// The base Jaspr Content layout for all sites.
///
/// Builds the `<head>` and `<body>` shell in [buildLayout] and [buildHead],
/// resolving each `<head>` item according to its targets and resolution rules:
///
/// - **Title**
///   - *Targets*: `<title>`, `meta[name="twitter:title"]`,
///     `meta[property="og:title"]`
///   - *Resolution*: Base title from `page.title ?? site.title` (trimmed).
///     `twitter:title` and `og:title` use the base title directly; `<title>`
///     appends ` | <titleBase>` when a base is resolved from
///     `page.titleBase ?? titleBase ?? site.titleBase`.
/// - **Description**
///   - *Targets*: `meta[name="description"]`,
///     `meta[name="twitter:description"]`, `meta[property="og:description"]`
///   - *Resolution*: `page.description` (trimmed); omitted when null or empty.
/// - **Robots**
///   - *Targets*: `meta[name="robots"]`
///   - *Resolution*: Emits `noindex` when `page.noindex` is `true` or `'true'`;
///     otherwise omitted.
/// - **Canonical & Page URL**
///   - *Targets*: `link[rel="canonical"]`, `meta[property="og:url"]`
///   - *Resolution*: `canonical` is omitted if `page.canonical` is `false` or
///     `'false'`; if `page.canonical` is a non-empty string, it is resolved
///     against `site.url`; otherwise defaults to the absolute page URL unless
///     `noindex` is set (then omitted). `og:url` uses the resolved canonical
///     URL if present, falling back to the absolute page URL.
/// - **Alternate JSON**
///   - *Targets*: `link[rel="alternate"][type="application/json"]`
///   - *Resolution*: `page.alternateJson` (trimmed); omitted when null or
///     empty.
/// - **Client Redirect**
///   - *Targets*: Inline `<script>` (`window.location.replace(...)`)
///   - *Resolution*: `page.redirectTo`; omitted when null or empty.
/// - **Icons**
///   - *Targets*: `link[rel="icon"]`, `link[rel="apple-touch-icon"]`
///   - *Resolution*: Always emits [iconUrl] (`64x64`) and [iconUrlApple]
///     (unsized); optionally emits [iconUrlApple152] (`152x152`),
///     [iconUrlApple180] (`180x180`), and [iconUrlApple167] (`167x167`) when
///     non-null. All URLs pass through [resolveAssetUrl].
/// - **Social Image & Card**
///   - *Targets*: `meta[name="twitter:card"]`, `meta[name="twitter:site"]`,
///     `meta[name="twitter:image"]`, `meta[name="twitter:image:alt"]`,
///     `meta[property="og:image"]`, `meta[property="og:image:alt"]`
///   - *Resolution*: Page image takes the first non-empty string from
///     `page.socialImage` -> `page.coverImage.url` -> `page.image`, falling
///     back to [resolveAssetUrl] on [twitterDefaultImageUrl], then resolved
///     against `site.url`. `twitter:card` is `summary_large_image` when a page
///     image is set, else `summary`. `twitter:site` uses [twitterSiteTag].
///     `og:image` is always emitted; `twitter:image` is omitted when no page
///     image is set and [omitDefaultTwitterImage] is `true`. Alt text
///     (`twitter:image:alt`, `og:image:alt`) is omitted when `page.socialImage`
///     is set, otherwise uses `page.coverImage.alt` if non-empty.
/// - **Site Verification**
///   - *Targets*: `meta[name="google-site-verification"]`
///   - *Resolution*: [googleSiteVerification] when non-null in production
///     builds; otherwise omitted.
/// - **Fonts & Stylesheets**
///   - *Targets*: `link[rel="preconnect"]`, `link[rel="stylesheet"]`
///   - *Resolution*: Preconnects to Google Fonts and `www.gstatic.com`, then
///     emits [fontUrls], the Glue cookie notification CSS, and cache-busted
///     [stylesUrl].
/// - **Scripts & Speculation Rules**
///   - *Targets*: `<script>`, `<script type="speculationrules">`,
///     `link[rel="prefetch"]`
///   - *Resolution*: Emits production GTM initialization ([tagManagerId]), the
///     Glue cookie banner script ([cookieNotificationCategory], [siteHost]),
///     per-page `page.js` entries (`{url, defer}`), [buildExtraHead], the
///     `lite-youtube` module script, and speculation rules plus prefetch
///     fallback links from [speculationUrls].
abstract class DashLayout implements PageLayout {
  const DashLayout();

  @override
  Pattern get name;

  List<String> get defaultBodyClasses => const [];

  /// Whether pages using this layout support switching to a dark theme.
  ///
  /// When `true`, the saved theme preference is applied before the page paints.
  bool get supportsDarkMode => true;

  /// Whether to render the `#skip-to-main` link at the top of `<body>`.
  bool get includeSkipToMain => true;

  /// Whether to include the `<noscript>` GTM fallback iframe in `<body>`.
  bool get includeGtmNoscript => false;

  /// Whether to omit the `twitter:image` meta tag when no page-specific
  /// social image (`socialImage`, `coverImage.url`, or `image`) is set.
  bool get omitDefaultTwitterImage => false;

  /// The cookie notification bar category passed to the Glue cookie script.
  String get cookieNotificationCategory => '2B';

  /// Optional Google Search Console site verification token emitted in
  /// production builds.
  String? get googleSiteVerification => null;

  String? get titleBase => null;
  String get siteHost;

  String get iconUrl;
  String get iconUrlApple;
  String? get iconUrlApple152 => null;
  String? get iconUrlApple167 => null;
  String? get iconUrlApple180 => null;
  String get twitterSiteTag;
  String get twitterDefaultImageUrl;

  String get tagManagerId;

  /// Resolves a build-time asset URL (such as an icon or default sharing image)
  /// using the active [BuildContext].
  ///
  /// Subclasses that hash or transform assets via `BuildContext` can override
  /// this to resolve paths dynamically.
  String resolveAssetUrl(BuildContext context, String url) => url;

  /// Returns page-specific URLs to eagerly speculate on, in addition to
  /// the document-level rules that match all internal links.
  ///
  /// Override in subclasses to provide page-specific URLs for
  /// eager prerendering and prefetching.
  ({Set<String> prerender, Set<String> prefetch}) speculationUrls(Page page) =>
      const (prerender: {}, prefetch: {});

  /// Font stylesheet URLs to load in the document head before site styles.
  ///
  /// Override this to add, remove, or replace site-level font resources.
  List<String> get fontUrls => const [
    'https://fonts.googleapis.com/css2?family=Google+Sans+Flex:opsz,wght@6..72,400..700&family=Google+Sans+Code:ital,wght@0,400..700;1,400..700&display=swap',
  ];

  /// The stylesheet URL for the site's built styles.
  String get stylesUrl => '/assets/css/main.css';

  Iterable<Component> buildExtraHead(Page page) => const [];

  @mustCallSuper
  Iterable<Component> buildHead(Page page) {
    final pageData = page.data.page;
    final siteData = page.data.site;

    final siteUrl = siteData['url'];
    if (siteUrl is! String) {
      throw Exception('Site URL not configured in site data.');
    }
    final siteBaseUrl = Uri.parse(siteUrl);

    final pageTitle = ((pageData['title'] ?? siteData['title']) as String)
        .trim();
    final pageDescription = (pageData['description'] as String?)?.trim();
    final coverImage = pageData['coverImage'];
    final coverImageUrl = switch (coverImage) {
      {'url': final String url} when url.isNotEmpty => url,
      _ => null,
    };
    final explicitSocialImage = switch (pageData['socialImage']) {
      final String url when url.isNotEmpty => url,
      _ => null,
    };
    final fallbackImage = switch (pageData['image']) {
      final String url when url.isNotEmpty => url,
      _ => null,
    };
    final pageImage = explicitSocialImage ?? coverImageUrl ?? fallbackImage;
    final socialImageAlt = switch (pageData) {
      {'socialImage': final String url} when url.isNotEmpty => null,
      {'coverImage': {'alt': final String alt}} when alt.isNotEmpty => alt,
      _ => null,
    };

    final resolvedTitleBase =
        (pageData['titleBase'] ?? titleBase ?? siteData['titleBase'])
            as String?;
    final windowTitle = resolvedTitleBase != null
        ? '$pageTitle | $resolvedTitleBase'
        : pageTitle;

    final noIndex =
        pageData['noindex'] == true || pageData['noindex'] == 'true';
    final pageUrl = _absoluteUrl(siteBaseUrl, page.url);
    final canonicalUrl = switch (pageData['canonical']) {
      false || 'false' => null,
      final String url when url.trim().isNotEmpty => _absoluteUrl(
        siteBaseUrl,
        url.trim(),
      ),
      _ => noIndex ? null : pageUrl,
    };
    final socialPageUrl = canonicalUrl ?? pageUrl;

    return [
      Component.element(tag: 'title', children: [.text(windowTitle)]),
      if (pageDescription case final String desc when desc.isNotEmpty)
        meta(name: 'description', content: desc),

      // Set indexing and canonical URL configuration.
      if (noIndex) const meta(name: 'robots', content: 'noindex'),
      if (canonicalUrl != null) link(rel: 'canonical', href: canonicalUrl),
      if (pageData['alternateJson'] case final String alternateJson
          when alternateJson.trim().isNotEmpty)
        link(
          rel: 'alternate',
          type: 'application/json',
          href: alternateJson.trim(),
          attributes: const {'title': 'JSON'},
        ),
      if (pageData['redirectTo'] case final String redirectTo
          when redirectTo.isNotEmpty)
        RawText('<script>window.location.replace("$redirectTo");</script>'),

      // Set site icons and social media metadata, resolving asset URLs with
      // BuildContext when overridden by subclasses.
      Builder(
        builder: (context) {
          final resolvedIconUrl = resolveAssetUrl(context, iconUrl);
          final resolvedIconUrlApple = resolveAssetUrl(context, iconUrlApple);
          final resolvedDefaultSocialImage = resolveAssetUrl(
            context,
            twitterDefaultImageUrl,
          );
          final socialImageUrl = _absoluteUrl(
            siteBaseUrl,
            pageImage ?? resolvedDefaultSocialImage,
          );

          return .fragment([
            link(
              rel: 'icon',
              href: resolvedIconUrl,
              attributes: const {'sizes': '64x64'},
            ),
            link(rel: 'apple-touch-icon', href: resolvedIconUrlApple),
            if (iconUrlApple152 case final url?)
              link(
                rel: 'apple-touch-icon',
                href: resolveAssetUrl(context, url),
                attributes: const {'sizes': '152x152'},
              ),
            if (iconUrlApple180 case final url?)
              link(
                rel: 'apple-touch-icon',
                href: resolveAssetUrl(context, url),
                attributes: const {'sizes': '180x180'},
              ),
            if (iconUrlApple167 case final url?)
              link(
                rel: 'apple-touch-icon',
                href: resolveAssetUrl(context, url),
                attributes: const {'sizes': '167x167'},
              ),

            meta(
              name: 'twitter:card',
              content: pageImage != null ? 'summary_large_image' : 'summary',
            ),
            meta(name: 'twitter:site', content: twitterSiteTag),
            meta(name: 'twitter:title', content: pageTitle),
            if (pageDescription case final String desc when desc.isNotEmpty)
              meta(name: 'twitter:description', content: desc),
            if (pageImage != null || !omitDefaultTwitterImage)
              meta(name: 'twitter:image', content: socialImageUrl),
            if (socialImageAlt != null)
              meta(name: 'twitter:image:alt', content: socialImageAlt),

            meta(attributes: {'property': 'og:title', 'content': pageTitle}),
            if (pageDescription case final String desc when desc.isNotEmpty)
              meta(attributes: {'property': 'og:description', 'content': desc}),
            meta(attributes: {'property': 'og:url', 'content': socialPageUrl}),
            meta(
              attributes: {'property': 'og:image', 'content': socialImageUrl},
            ),
            if (socialImageAlt != null)
              meta(
                attributes: {
                  'property': 'og:image:alt',
                  'content': socialImageAlt,
                },
              ),
          ]);
        },
      ),

      if (productionBuild && googleSiteVerification != null)
        meta(
          name: 'google-site-verification',
          content: googleSiteVerification!,
        ),

      // Set site fonts and related preconnection information.
      const link(rel: 'preconnect', href: 'https://fonts.googleapis.com'),
      const link(
        rel: 'preconnect',
        href: 'https://fonts.gstatic.com',
        attributes: {'crossorigin': ''},
      ),
      const link(rel: 'preconnect', href: 'https://www.gstatic.com'),
      for (final font in fontUrls) link(rel: 'stylesheet', href: font),

      // Load the managed cookie banner styles before our theme overrides.
      const link(
        rel: 'stylesheet',
        href:
            'https://www.gstatic.com/glue/cookienotificationbar/'
            'cookienotificationbar.min.css',
      ),

      link(
        rel: 'stylesheet',
        href: cacheBustedBuildAssetUrl(stylesUrl),
      ),

      // Initialize GTM after the cookie banner indicates.
      // If changing or removing the cookie banner setup,
      // ensure this setup is updated as well.
      if (productionBuild)
        script(
          content:
              '''
window.dataLayer = window.dataLayer || [];
function glueCookieNotificationBarLoaded() {
  (function(w,d,s,l,i){w[l]=w[l]||[];w[l].push({'gtm.start':
  new Date().getTime(),event:'gtm.js'});var f=d.getElementsByTagName(s)[0],
  j=d.createElement(s),dl=l!='dataLayer'?'&l='+l:'';j.async=true;j.src=
  'https://www.googletagmanager.com/gtm.js?id='+i+dl;f.parentNode.insertBefore(j,f);
  })(window,document,'script','dataLayer','$tagManagerId');
}
''',
        ),

      // The managed cookie script handles
      // regional visibility and dismissal.
      // If you change or remove this script,
      // revisit GTM initialization above.
      // Google could also update this script independently
      // requiring changes to our GTM setup.
      script(
        src:
            'https://www.gstatic.com/glue/cookienotificationbar/'
            'cookienotificationbar.min.js',
        attributes: {
          'data-glue-cookie-notification-bar-category':
              cookieNotificationCategory,
          'data-glue-cookie-notification-bar-site-id': siteHost,
        },
        defer: true,
      ),

      // Set site scripts.
      if (pageData['js'] case final List<Object?> jsList)
        for (final js in jsList)
          if (js case {'url': final String jsUrl, 'defer': final Object? defer})
            script(
              src: jsUrl,
              attributes: {if (defer == 'true' || defer == true) 'defer': ''},
            ),
      ...buildExtraHead(page),

      const script(
        src: 'https://cdn.jsdelivr.net/npm/@justinribeiro/lite-youtube@1.8.2/lite-youtube.js',
        attributes: {
          'type': 'module',
          'integrity': 'sha256-Jy0j0fUMJ2T3WxSEs2WjHLrS+3DlO7S9DItQtP55FII=',
          'crossorigin': 'anonymous',
          'referrerpolicy': 'no-referrer',
        },
      ),

      // Add speculation rules and prefetch fallback links for
      // URLs provided by subclass overrides of speculationUrls.
      ..._buildSpeculationRulesHead(page),
    ];
  }

  Component buildBody(Page page, Component child);

  @override
  Component buildLayout(Page page, Component child) {
    final pageData = page.data.page;
    final bodyClass = pageData['bodyClass'] as String?;
    final bodyTags = pageData['bodyTags'] as String?;
    final classes = [
      if (bodyClass != null && bodyClass.isNotEmpty) bodyClass,
      if (bodyTags != null && bodyTags.isNotEmpty)
        ...bodyTags.split(' ').where((t) => t.isNotEmpty),
      ...defaultBodyClasses,
    ];

    return Component.element(
      tag: 'html',
      attributes: {'lang': 'en', 'dir': 'ltr'},
      children: [
        Component.element(
          tag: 'head',
          children: [
            const meta(charset: 'utf-8'),
            const meta(
              name: 'viewport',
              content: 'width=device-width, initial-scale=1',
            ),
            ...buildHead(page),
          ],
        ),
        Component.element(
          tag: 'body',
          classes: classes.isEmpty ? null : classes.toClasses,
          children: [
            // The theme setting logic should remain before other scripts to
            // avoid a flash of the initial theme on load.
            if (supportsDarkMode) themeInitScript,
            if (includeGtmNoscript && productionBuild)
              RawText(
                '<noscript><iframe src="https://www.googletagmanager.com/ns.html?id=$tagManagerId" height="0" width="0" style="display:none;visibility:hidden"></iframe></noscript>',
              ),
            if (includeSkipToMain)
              const a(
                id: 'skip-to-main',
                classes: 'filled-button',
                href: '#site-content-title',
                attributes: {'tabindex': '1'},
                [.text('Skip to main content')],
              ),
            buildBody(page, child),
          ],
        ),
      ],
    );
  }

  /// Builds the banner component for the given [page].
  Component? buildBanner(Page page) {
    final showBanner =
        (page.data.page['showBanner'] as bool?) ??
        (page.data.site['showBanner'] as bool?) ??
        false;
    if (showBanner) {
      if (page.data['banner'] case final Map<Object?, Object?> bannerData) {
        return DashBanner(BannerContent.fromMap(bannerData));
      }
    }

    return null;
  }

  /// Builds the speculation rules `<script>` and `<link rel="prefetch">`
  /// fallback tags for the given [page].
  ///
  /// Includes page-specific list rules from [speculationUrls] and
  /// document rules that prefetch internal links on hover (`moderate`)
  /// and prerender them on click (`conservative`).
  ///
  /// Add the `no-prerender` class to a link to
  /// exclude it from document-level prerendering.
  List<Component> _buildSpeculationRulesHead(Page page) {
    final (:prerender, :prefetch) = speculationUrls(page);

    // Exclude prerendered URLs from the prefetch list since
    // prerendering is a superset of prefetching.
    final prefetchOnly = prefetch.difference(prerender);

    // Document rules to match same-origin links across the page.
    const internalLink = {'href_matches': '/*'};
    const notNoPrerender = {
      'not': {'selector_matches': '.no-prerender'},
    };

    final rules = jsonEncode({
      'prefetch': [
        // Prefetch internal links on hover.
        {
          'where': internalLink,
          'eagerness': 'moderate',
        },
        // Prefetch specific URLs from the page eagerly.
        if (prefetchOnly.isNotEmpty)
          {
            'urls': [...prefetchOnly],
          },
      ],
      'prerender': [
        // Prerender internal links on click,
        // unless the link has the 'no-prerender' class.
        {
          'where': {
            'and': [internalLink, notNoPrerender],
          },
          'eagerness': 'conservative',
        },
        // Prerender specific URLs from the page eagerly.
        if (prerender.isNotEmpty)
          {
            'urls': [...prerender],
            'eagerness': 'eager',
          },
      ],
    }).replaceAll('</', r'<\/');

    return [
      RawText('<script type="speculationrules">$rules</script>'),
      // Fall back to prefetch link tags for browsers without
      // Speculation Rules API support.
      for (final url in {...prerender, ...prefetch})
        link(rel: 'prefetch', href: url),
    ];
  }
}

/// Resolves [url] against [siteBaseUrl] to produce an absolute URL.
///
/// If [url] already has a scheme, it's returned unchanged.
String _absoluteUrl(Uri siteBaseUrl, String url) =>
    Uri.parse(url).hasScheme ? url : siteBaseUrl.resolve(url).toString();
