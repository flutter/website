// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// The pages in the Flutter Bench section's sub-navigation.
enum BenchPage {
  leaderboard('Leaderboard', '/flutterbench', opensPastHero: false),
  methodology('Methodology', '/flutterbench/methodology'),
  insights('Insights', '/flutterbench/insights');

  const BenchPage(this.label, this.href, {this.opensPastHero = true});

  /// The tab label.
  final String label;

  /// The page's URL path.
  final String href;

  /// Whether the page opens scrolled past the hero to the sub-navigation
  /// when its URL has no fragment.
  ///
  /// The leaderboard is the section's landing page, so it opens on the hero
  /// and only scrolls when linked to with its [anchor].
  final bool opensPastHero;

  /// The ID of the sub-navigation on this page, used as a link fragment,
  /// or `null` if the page scrolls to it without one.
  String? get anchor => opensPastHero ? null : name;

  /// The URL that opens this page scrolled past the hero,
  /// with the sub-navigation right below the site header.
  String get pastHeroHref => switch (anchor) {
    final anchor? => '$href#$anchor',
    null => href,
  };

  /// Returns the page at [url], or [leaderboard] if there isn't one.
  static BenchPage fromUrl(String url) {
    final path = url.length > 1 && url.endsWith('/')
        ? url.substring(0, url.length - 1)
        : url;
    return values.firstWhere(
      (page) => page.href == path,
      orElse: () => leaderboard,
    );
  }
}

/// Sub-navigation tabs for the Flutter Bench section.
///
/// Renders a horizontal set of tab links below the page heading.
/// Each tab links to its page's [BenchPage.pastHeroHref],
/// so following a tab lands with the tabs right below the site header
/// instead of on the hero.
class BenchSubnav extends StatelessComponent {
  const BenchSubnav({required this.activePage, super.key});

  /// The page currently shown.
  final BenchPage activePage;

  @override
  Component build(BuildContext context) {
    return .fragment([
      nav(
        id: activePage.anchor,
        classes: 'bench-subnav',
        attributes: const {'aria-label': 'Flutter Bench'},
        [
          for (final page in BenchPage.values)
            a(
              href: page.pastHeroHref,
              classes: [
                'bench-subnav-tab',
                if (page == activePage) 'active',
              ].join(' '),
              attributes: {if (page == activePage) 'aria-current': 'page'},
              [.text(page.label)],
            ),
        ],
      ),
      if (activePage.opensPastHero)
        const script(content: _scrollPastHeroScript),
    ]);
  }
}

/// Scrolls the sub-navigation to the top of the viewport once the page
/// has been parsed, honoring its `scroll-margin-top`.
///
/// Does nothing if the URL has a fragment, which the browser scrolls to,
/// or on a reload or history navigation, where the browser restores
/// the previous scroll position.
const String _scrollPastHeroScript = """
(function () {
  if (location.hash) return;
  var entry = performance.getEntriesByType('navigation')[0];
  if (entry && entry.type !== 'navigate') return;
  function scrollPastHero() {
    var subnav = document.querySelector('.bench-subnav');
    if (subnav) subnav.scrollIntoView();
  }
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', scrollPastHero);
  } else {
    scrollPastHero();
  }
})();
""";
