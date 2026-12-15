// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'dart:async';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/components/layout/theme_switcher.dart';
import 'package:site_shared/material_symbols.dart';
import 'package:site_shared/search.dart';
import 'package:site_shared/util.dart';
import 'package:universal_web/web.dart' as web;

import '../../data/nav_items.dart';
import '../../models/layout/nav_content.dart';
import '../../utils/scroll_spy.dart';

const String _docsBaseUrl = String.fromEnvironment(
  'DOCS_BASE_URL',
  defaultValue: 'https://docs.flutter.dev',
);
const String _wwwBaseUrl = String.fromEnvironment(
  'WWW_BASE_URL',
  defaultValue: 'https://flutter.dev',
);
const String _docsPagefindUrl = String.fromEnvironment(
  'DOCS_PAGEFIND_URL',
  defaultValue: '$_docsBaseUrl/pagefind/',
);
const String _dartBaseUrl = String.fromEnvironment(
  'DART_BASE_URL',
  defaultValue: 'https://dart.dev',
);
const String _dartPagefindUrl = String.fromEnvironment(
  'DART_PAGEFIND_URL',
  defaultValue: '$_dartBaseUrl/pagefind/',
);

@client
class Header extends StatefulComponent {
  const Header({
    super.key,
    required this.contrastLogoSrc,
    required this.defaultLogoSrc,
    required this.darkLogoSrc,
    this.banner,
    required this.pageUrl,
    required this.supportsDarkMode,
  });

  final String contrastLogoSrc;
  final String defaultLogoSrc;
  final String darkLogoSrc;
  final Component? banner;
  final String pageUrl;

  /// Whether the current page supports a dark theme,
  /// in which case the header includes a theme switcher.
  final bool supportsDarkMode;

  @override
  State<Header> createState() => _HeaderState();
}

class _HeaderState extends State<Header> {
  // TODO: This state should be handled outside this component,
  //  and handled with CSS.
  bool _inHomeHero = false;
  bool _navOpen = false;
  bool _isMobile = false;
  String? _expandedMenuKey;
  StreamSubscription<void>? _resizeSubscription;
  late final String _effectiveDocsBaseUrl = _resolveDocsPreviewUrl();

  static const String _previewStorageKey = 'docs_preview_url';

  static String _resolveDocsPreviewUrl() {
    if (!kIsWeb) return _docsBaseUrl;

    final host = Uri.base.host;
    final isPreviewHost =
        !productionBuild ||
        host.endsWith('.web.app') ||
        host.endsWith('.firebaseapp.com');
    if (!isPreviewHost) return _docsBaseUrl;

    final queryValue = Uri.base.queryParameters['docs_preview'];
    if (queryValue != null) {
      final trimmed = queryValue.trim();
      if (trimmed.isEmpty) {
        web.window.sessionStorage.removeItem(_previewStorageKey);
        return _docsBaseUrl;
      }
      if (_isAllowedPreviewOrigin(trimmed) case final normalized?) {
        web.window.sessionStorage.setItem(_previewStorageKey, normalized);
        return normalized;
      }
    }

    final stored = web.window.sessionStorage.getItem(_previewStorageKey);
    if (stored != null) {
      if (_isAllowedPreviewOrigin(stored) case final normalized?) {
        return normalized;
      }
    }
    return _docsBaseUrl;
  }

  static String? _isAllowedPreviewOrigin(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasAuthority) return null;
    final validScheme =
        uri.scheme == 'https' ||
        (uri.scheme == 'http' &&
            (uri.host == 'localhost' || uri.host == '127.0.0.1'));
    final validHost =
        ((uri.host.endsWith('.web.app') ||
                uri.host.endsWith('.firebaseapp.com')) &&
            uri.host.startsWith('flutter-')) ||
        uri.host == 'localhost' ||
        uri.host == '127.0.0.1';
    if (!validScheme || !validHost) return null;
    return uri.origin;
  }

  void _toggleMobileNav() {
    setState(() {
      _navOpen = !_navOpen;

      if (kIsWeb) {
        web.document.body?.style.overflow = _navOpen ? 'hidden' : 'auto';
      }
    });
  }

  void _handleMobileClick(String key, web.Event e) {
    if (!_isMobile) return;

    e.preventDefault();
    setState(() {
      _expandedMenuKey = _expandedMenuKey == key ? null : key;
    });
  }

  /// Checks if any internal path within [item] matches the current page.
  bool _isActive(NavItem item) {
    final pageUrl = component.pageUrl;
    if (_matchesPage(item.href, pageUrl)) return true;

    for (final link in [...item.items, ...?item.secondColumn]) {
      if (_matchesPage(link.href, pageUrl)) return true;
      for (final subItem in link.subItems) {
        if (_matchesPage(subItem.href, pageUrl)) return true;
      }
    }
    return false;
  }

  void _onResize(web.Event e) {
    final wasMobile = _isMobile;
    _updateIsMobile();
    if (!_isMobile && _navOpen) {
      // If the navigation menu is open and the window is
      // no longer mobile width, close the navigation menu.
      _toggleMobileNav();
    } else if (_isMobile != wasMobile) {
      setState(() {});
    }
  }

  void _updateIsMobile() {
    _isMobile = kIsWeb && web.window.innerWidth < 1024;
  }

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _updateIsMobile();
      _resizeSubscription = web.EventStreamProviders.resizeEvent
          .forTarget(web.window)
          .listen(_onResize);
      scroll.addListener(_onScrollChanged);
    }
  }

  @override
  void dispose() {
    if (_resizeSubscription case final resizeSubscription?) {
      unawaited(resizeSubscription.cancel());
    }
    scroll.removeListener(_onScrollChanged);
    super.dispose();
  }

  void _onScrollChanged() {
    setState(() {
      _inHomeHero = scroll.activeIds.contains(ScrollId.inHero);
    });
  }

  @override
  Component build(BuildContext context) {
    final headerClasses = [
      if (!_navOpen && _inHomeHero) 'hide',
      if (_isMobile) 'mobile',
      if (_isMobile && _navOpen) 'mobile-nav-open',
      'site-header',
    ].toClasses;

    final isBlog = component.pageUrl.startsWith('/blog');

    return header(
      classes: headerClasses,
      attributes: const {'role': 'banner'},
      [
        ?component.banner,
        div(classes: 'content', [
          div([
            div(classes: 'logo logo-contrast', [
              a(href: '/', [
                img(
                  src: component.contrastLogoSrc,
                  width: 154,
                  height: 44,
                  alt: 'Flutter',
                ),
              ]),
            ]),
            div(classes: 'logo logo-default', [
              a(href: '/', [
                img(
                  classes: 'light-mode-visible',
                  src: component.defaultLogoSrc,
                  width: 156,
                  height: 44,
                  alt: 'Flutter',
                ),
                // Don't load the dark logo on pages without dark mode, and
                // lazy load it otherwise so it's only fetched when displayed.
                if (component.supportsDarkMode)
                  img(
                    classes: 'dark-mode-visible',
                    src: component.darkLogoSrc,
                    width: 156,
                    height: 44,
                    alt: 'Flutter',
                    loading: MediaLoading.lazy,
                  ),
              ]),
            ]),
            if (isBlog)
              const a(
                href: '/blog',
                classes: 'subtype',
                attributes: {'translate': 'no'},
                [.text('Blog')],
              ),
          ]),
          div(classes: 'tray', [
            nav(
              attributes: const {'role': 'navigation'},
              [
                ul([
                  for (final item in headerNavItems)
                    _NavEntry(
                      data: item,
                      isActive: _isActive(item),
                      isExpanded: _isMobile && _expandedMenuKey == item.id,
                      onMobileClick: item.hasDropdown
                          ? (e) => _handleMobileClick(item.id, e)
                          : null,
                      pageUrl: component.pageUrl,
                    ),
                ]),
              ],
            ),
            SiteSearchDialogView(
              triggerLabel: 'Search',
              triggerAriaLabel: 'Search flutter.dev',
              placeholder: 'Search flutter.dev…',
              primaryBaseUrl: _wwwBaseUrl,
              crossSiteToggleLabel: 'Search across sites',
              crossSiteDescription:
                  'Searches across Flutter Docs (docs.flutter.dev), '
                  'Flutter (flutter.dev), and Dart (dart.dev).',
              visibleFilterKeys: const ['section'],
              crossSiteVisibleFilterKeys: const ['site'],
              mergedIndexes: [
                SearchIndexSource(
                  bundlePath: _effectiveDocsBaseUrl == _docsBaseUrl
                      ? _docsPagefindUrl
                      : '$_effectiveDocsBaseUrl/pagefind/',
                  baseUrl: _effectiveDocsBaseUrl,
                  label: 'Flutter Docs',
                  optional: true,
                ),
                const SearchIndexSource(
                  bundlePath: _dartPagefindUrl,
                  baseUrl: _dartBaseUrl,
                  label: 'Dart',
                  optional: true,
                ),
              ],
            ),
            if (component.supportsDarkMode) const NestedThemeSwitcher(),
            const a(
              href: 'https://docs.flutter.dev/get-started/quick',
              id: 'get-started__header',
              classes: 'btn',
              [.text('Get started')],
            ),
            if (!_navOpen)
              button(
                classes: 'icon-btn hamburger',
                events: {'click': (_) => _toggleMobileNav()},
                const [
                  Icon(MaterialSymbols.menu, label: 'Open navigation menu'),
                ],
              ),
            if (_navOpen)
              button(
                classes: 'icon-btn close',
                events: {'click': (_) => _toggleMobileNav()},
                const [
                  Icon(MaterialSymbols.close, label: 'Close navigation menu'),
                ],
              ),
          ]),
        ]),
      ],
    );
  }
}

/// Whether [path] matches [pageUrl] for active-state highlighting.
bool _matchesPage(String path, String pageUrl) {
  if (path.startsWith('http')) return false;
  if (path == '/') return pageUrl == '/';
  return pageUrl == path || pageUrl.startsWith('$path/');
}

/// A top-level navigation entry in the header.
class _NavEntry extends StatelessComponent {
  const _NavEntry({
    required this.data,
    this.isActive = false,
    this.isExpanded = false,
    this.onMobileClick,
    required this.pageUrl,
  });

  final NavItem data;
  final bool isActive;
  final bool isExpanded;
  final void Function(web.Event)? onMobileClick;
  final String pageUrl;

  @override
  Component build(BuildContext context) {
    if (!data.hasDropdown) {
      return li([
        a(
          href: data.href,
          classes: ['btn', 'top-level', if (isActive) 'active'].toClasses,
          [.text(data.label)],
        ),
      ]);
    }

    return li(
      classes: isExpanded ? 'selected' : null,
      [
        a(
          href: data.href,
          classes: ['btn', 'top-level', if (isActive) 'active'].toClasses,
          events: {
            'click': ?onMobileClick,
          },
          [
            .text('${data.label} '),
            const Icon(MaterialSymbols.arrow_drop_down),
          ],
        ),
        const div(classes: 'dd-connector', []),
        div(
          classes: ['dd', if (data.secondColumn != null) 'dd-double'].toClasses,
          [
            ul([
              _NavDropdownLink(
                NavLink(
                  label: 'Overview',
                  href: data.href,
                ),
                mobileOnly: true,
                pageUrl: pageUrl,
              ),
              for (final link in data.items)
                _NavDropdownLink(link, pageUrl: pageUrl),
            ]),
            if (data.secondColumn case final secondColumn?)
              ul([
                for (final link in secondColumn)
                  _NavDropdownLink(link, pageUrl: pageUrl),
              ]),
          ],
        ),
      ],
    );
  }
}

/// A link within a navigation dropdown menu.
class _NavDropdownLink extends StatelessComponent {
  const _NavDropdownLink(
    this.link, {
    this.mobileOnly = false,
    this.isNested = false,
    required this.pageUrl,
  });

  final NavLink link;
  final bool mobileOnly;
  final bool isNested;
  final String pageUrl;

  @override
  Component build(BuildContext context) {
    return li(
      classes: mobileOnly ? 'mobile-only' : null,
      [
        a(
          classes: [
            'btn',
            if (isNested) 'subMenu',
            if (pageUrl == link.href) 'active',
          ].toClasses,
          href: link.href,
          target: link.isExternal ? Target.blank : null,
          [.text(link.label)],
        ),
        if (link.subItems.isNotEmpty)
          ul([
            for (final subItem in link.subItems)
              _NavDropdownLink(subItem, isNested: true, pageUrl: pageUrl),
          ]),
      ],
    );
  }
}
