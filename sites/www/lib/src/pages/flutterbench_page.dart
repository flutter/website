// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../models/content/flutter_bench.dart';
import '../utils/data_utils.dart';

/// Server-side page component for `/flutterbench`.
///
/// Renders the page heading with the current results snapshot,
/// loaded from `content/flutterbench/results.json`.
/// Parsing happens on the server, so malformed results fail the build.
///
/// Any Markdown content wrapped by the component renders below the
/// heading, inside the same container:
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

  /// Static content rendered below the page heading.
  final Component? child;

  @override
  Component build(BuildContext context) {
    final results = context.decodeJsonObject(
      'flutterbench.results',
      BenchResults.fromJson,
    );
    final snapshot = results.snapshot;
    final environment = snapshot.environment;

    return main_(classes: 'flutterbench-page', [
      div(classes: 'container', [
        div(classes: 'bench-header', [
          const h1(classes: 'bench-title', [.text('FlutterBench')]),
          const p(classes: 'bench-subtitle', [
            .text(
              'FlutterBench measures how effectively AI coding '
              'agents and models build Flutter and Dart apps.',
            ),
          ]),
          p(classes: 'bench-snapshot-meta', [
            .text(
              '${snapshot.label} results · '
              'Flutter ${environment.flutterVersion} · '
              'Dart ${environment.dartVersion}',
            ),
          ]),
        ]),
        ?child,
      ]),
    ]);
  }
}
