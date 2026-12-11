// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/flutterbench/flutterbench_interactive.dart';
import '../models/content/flutter_bench.dart';
import '../utils/asset_utils.dart';
import '../utils/data_utils.dart';

/// Server-side page component for the `/flutterbench` leaderboard.
///
/// Passes the raw JSON from `content/flutterbench/results.json`
/// to the client-hydrated [FlutterBenchInteractive] leaderboard.
/// The page's hero and sub-navigation come from `FlutterBenchLayout`.
///
/// Any Markdown content wrapped by the component renders below the
/// leaderboard, inside the same container width:
///
/// ```md
/// <FlutterBenchPage>
///
/// Markdown content...
///
/// </FlutterBenchPage>
/// ```
class FlutterBenchPage extends StatelessComponent {
  const FlutterBenchPage({this.child, super.key});

  /// Creates a [FlutterBenchPage] from Markdown element attributes.
  static FlutterBenchPage fromAttrs(
    Map<String, String> attrs,
    Component? child,
  ) => FlutterBenchPage(child: child);

  /// Static content rendered below the leaderboard.
  final Component? child;

  @override
  Component build(BuildContext context) {
    // Parse on the server so malformed results fail the build,
    // then pass the validated raw JSON across to the client.
    final rawJson = context.decodeJsonObject('flutterbench.results', (json) {
      BenchResults.fromJson(json);
      return json;
    });

    // The hero's "Check the leaderboard" link targets this ID.
    return main_(id: 'leaderboard', classes: 'flutterbench-page', [
      FlutterBenchInteractive(
        rawResultsJson: rawJson,
        rawDatasetJson: context.decodeJsonObject(
          'flutterbench.dataset_tasks',
          (json) => json,
        ),
        providerLogos: {
          for (final provider in _providersWithLogos)
            provider: context.asset('images/provider-$provider.svg'),
        },
      ),
      if (child case final child?) div(classes: 'container', [child]),
    ]);
  }

  /// Model providers with a logo at
  /// `content/flutterbench/images/provider-<provider>.svg`.
  static const _providersWithLogos = ['anthropic', 'google', 'openai'];
}
