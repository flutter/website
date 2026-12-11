// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// The pages in the Flutter Bench section's sub-navigation.
enum BenchPage {
  leaderboard('Leaderboard', '/flutterbench'),
  methodology('Methodology', '/flutterbench/methodology'),
  insights('Insights', '/flutterbench/insights');

  const BenchPage(this.label, this.href);

  /// The tab label.
  final String label;

  /// The page's URL path.
  final String href;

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
class BenchSubnav extends StatelessComponent {
  const BenchSubnav({required this.activePage, super.key});

  /// The page currently shown.
  final BenchPage activePage;

  @override
  Component build(BuildContext context) {
    return nav(
      classes: 'bench-subnav',
      attributes: const {'aria-label': 'Flutter Bench'},
      [
        for (final page in BenchPage.values)
          a(
            href: page.href,
            classes: [
              'bench-subnav-tab',
              if (page == activePage) 'active',
            ].join(' '),
            attributes: {if (page == activePage) 'aria-current': 'page'},
            [.text(page.label)],
          ),
      ],
    );
  }
}
