// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// The pages in the FlutterBench section's sub-navigation.
enum BenchPage {
  leaderboard('Leaderboard', '/flutterbench'),
  dataset('Dataset', '/flutterbench/dataset');

  const BenchPage(this.label, this.href);

  /// The tab label.
  final String label;

  /// The page's URL path.
  final String href;

  /// Returns the page whose [name] is [value],
  /// or [leaderboard] if there isn't one.
  static BenchPage fromName(String? value) =>
      values.asNameMap()[value] ?? leaderboard;
}

/// Sub-navigation tabs for the FlutterBench section.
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
      attributes: const {'aria-label': 'FlutterBench'},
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
