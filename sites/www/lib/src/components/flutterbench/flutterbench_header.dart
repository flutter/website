// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'bench_subnav.dart';

/// The shared heading for FlutterBench's long-form pages.
///
/// Renders the page title, subtitle, and sub-navigation tabs.
/// Used from Markdown as `<FlutterBenchHeader activePage="dataset" />`.
class FlutterBenchHeader extends StatelessComponent {
  const FlutterBenchHeader({
    this.activePage = BenchPage.leaderboard,
    super.key,
  });

  /// Creates a [FlutterBenchHeader] from Markdown element attributes.
  ///
  /// Attribute names are lowercased by the Markdown parser.
  static FlutterBenchHeader fromAttrs(Map<String, String> attrs) =>
      FlutterBenchHeader(activePage: BenchPage.fromName(attrs['activepage']));

  /// The page highlighted in the sub-navigation.
  final BenchPage activePage;

  @override
  Component build(BuildContext context) {
    return div(classes: 'flutterbench-page', [
      div(classes: 'container', [
        const div(classes: 'bench-header', [
          h1(classes: 'bench-title', [.text('FlutterBench')]),
          p(classes: 'bench-subtitle', [
            .text(
              'FlutterBench measures how effectively AI coding '
              'agents and models build Flutter and Dart apps.',
            ),
          ]),
        ]),
        BenchSubnav(activePage: activePage),
      ]),
    ]);
  }
}
