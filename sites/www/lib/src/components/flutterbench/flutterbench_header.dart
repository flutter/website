// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'bench_subnav.dart';

/// The shared heading for Flutter Bench's long-form pages.
///
/// Renders the page title, an optional subtitle, and the sub-navigation tabs.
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
    return div(classes: 'flutterbench-page', [
      div(classes: 'container', [
        div(classes: 'bench-header', [
          h1(classes: 'bench-title', [.text(title)]),
          if (subtitle case final subtitle?)
            p(classes: 'bench-subtitle', [.text(subtitle)]),
        ]),
        BenchSubnav(activePage: activePage),
      ]),
    ]);
  }
}
