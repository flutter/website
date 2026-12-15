// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/layout/menu_toggle.dart';
import 'package:site_shared/components/layout/site_switcher.dart';
import 'package:site_shared/components/layout/theme_switcher.dart';
import 'package:site_shared/search.dart';
import 'package:site_shared/util.dart';

import '../../utils/active_nav.dart';

const String _docsBaseUrl = String.fromEnvironment(
  'DOCS_BASE_URL',
  defaultValue: 'https://docs.flutter.dev',
);
const String _wwwBaseUrl = String.fromEnvironment(
  'WWW_BASE_URL',
  defaultValue: 'https://flutter.dev',
);
const String _wwwPagefindUrl = String.fromEnvironment(
  'WWW_PAGEFIND_URL',
  defaultValue: '$_wwwBaseUrl/pagefind/',
);
const String _dartBaseUrl = String.fromEnvironment(
  'DART_BASE_URL',
  defaultValue: 'https://dart.dev',
);
const String _dartPagefindUrl = String.fromEnvironment(
  'DART_PAGEFIND_URL',
  defaultValue: '$_dartBaseUrl/pagefind/',
);

/// The site-wide top navigation bar.
class DashHeader extends StatelessComponent {
  const DashHeader({super.key});

  @override
  Component build(BuildContext context) {
    final pageUrlPath = context.page.url;
    final activeEntry = activeNavEntry(pageUrlPath);

    return header(id: 'site-header', [
      nav(classes: 'navbar', [
        const a(
          id: 'site-primary-logo',
          classes: 'site-wordmark',
          href: '/',
          attributes: {
            'aria-label': 'Go to the Flutter docs homepage.',
            'title': 'Go to the Flutter docs homepage.',
          },
          [
            img(
              src: '/assets/images/branding/flutter/logo/default.svg',
              alt: 'Flutter logo',
              width: 28,
              height: 35,
            ),
            span(
              classes: 'name',
              attributes: {'translate': 'no'},
              [.text('Flutter')],
            ),
            span(
              classes: 'subtype',
              [.text('Docs')],
            ),
          ],
        ),

        ul(classes: 'nav-items', [
          _NavItem(
            href: '/',
            label: 'Guides',
            isActive: activeEntry == ActiveNavEntry.home,
          ),
          _NavItem(
            href: '/learn/pathway',
            label: 'Learn',
            isActive: activeEntry == ActiveNavEntry.learn,
          ),
          _NavItem(
            href: '/ai/get-started',
            label: 'AI',
            isActive: activeEntry == ActiveNavEntry.ai,
          ),
          const _NavItem(
            href: 'https://api.flutter.dev',
            label: 'Reference',
            openInNewTab: true,
          ),
        ]),

        div(
          classes: 'navbar-contents',
          [
            SiteSearchDialog(
              triggerLabel: 'Search',
              triggerAriaLabel: 'Search Flutter docs',
              placeholder: 'Search Flutter docs…',
              primaryBaseUrl: _docsBaseUrl,
              crossSiteToggleLabel: 'Search across sites',
              crossSiteDescription:
                  'Searches across Flutter Docs (docs.flutter.dev), '
                  'Flutter (flutter.dev), and Dart (dart.dev).',
              visibleFilterKeys: const ['section'],
              crossSiteVisibleFilterKeys: const ['site'],
              openFromQueryParam: true,
              mergedIndexes: [
                const SearchIndexSource(
                  bundlePath: _wwwPagefindUrl,
                  baseUrl: _wwwBaseUrl,
                  label: 'flutter.dev',
                  optional: true,
                ).toMap(),
                const SearchIndexSource(
                  bundlePath: _dartPagefindUrl,
                  baseUrl: _dartBaseUrl,
                  label: 'Dart',
                  optional: true,
                ).toMap(),
              ],
            ),
            const ThemeSwitcher(),
            const SiteSwitcher(),
            if (context.page.data['sidenav'] != null) const MenuToggle(),
          ],
        ),
      ]),
    ]);
  }
}

class _NavItem extends StatelessComponent {
  const _NavItem({
    required this.href,
    required this.label,
    this.isActive = false,
    this.openInNewTab = false,
  });

  final String href;
  final String label;
  final bool isActive;
  final bool openInNewTab;

  @override
  Component build(BuildContext _) => li([
    a(
      href: href,
      classes: ['nav-link', 'text-button', if (isActive) 'active'].toClasses,
      attributes: openInNewTab ? {'target': '_blank', 'rel': 'noopener'} : null,
      [.text(label)],
    ),
  ]);
}
