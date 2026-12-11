// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../utils/asset_utils.dart';
import 'bench_subnav.dart';

/// The header shared by every Flutter Bench page:
/// a hero banner with the title, subtitle, a link to the leaderboard,
/// and the decorative illustration, followed by the sub-navigation tabs.
///
/// `FlutterBenchLayout` renders it from each page's front matter.
class FlutterBenchHeader extends StatelessComponent {
  const FlutterBenchHeader({
    required this.title,
    required this.activePage,
    this.subtitle,
    super.key,
  });

  /// The page's visible `<h1>` heading.
  final String title;

  /// Optional text shown below [title].
  final String? subtitle;

  /// The page highlighted in the sub-navigation.
  final BenchPage activePage;

  @override
  Component build(BuildContext context) {
    return div(classes: 'flutterbench-page bench-page-header has-hero', [
      section(classes: 'bench-hero', [
        div(classes: 'container bench-hero-inner', [
          div(classes: 'bench-header', [
            h1(classes: 'bench-title', [.text(title)]),
            if (subtitle case final subtitle?)
              p(classes: 'bench-subtitle', [.text(subtitle)]),
            a(
              // An absolute path, so it also works from the other pages.
              href: '${BenchPage.leaderboard.href}#leaderboard',
              classes: 'btn bench-hero-cta',
              const [.text('Check the leaderboard')],
            ),
          ]),
          img(
            classes: 'bench-hero-art',
            src: context.asset('images/background_image.webp'),
            attributes: {
              'srcset':
                  '${context.asset('images/background_image.webp')} 1x, '
                  '${context.asset('images/background_image2x.webp')} 2x',
            },
            // Decorative, so screen readers skip it.
            alt: '',
            width: 1440,
            height: 612,
          ),
        ]),
      ]),
      div(classes: 'container', [BenchSubnav(activePage: activePage)]),
    ]);
  }
}
