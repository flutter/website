// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../components/flutterbench/bench_subnav.dart';
import '../components/flutterbench/flutterbench_interactive.dart';
import '../models/content/flutter_bench.dart';
import '../utils/asset_utils.dart';
import '../utils/data_utils.dart';

/// Server-side page component for `/flutterbench`.
///
/// Renders a hero banner with the page title and subtitle (from the
/// `heading` or `title` and the `subtitle` or `description` front matter),
/// then passes the raw JSON from `content/flutterbench/results.json`
/// to the client-hydrated [FlutterBenchInteractive] leaderboard.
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
    final pageData = context.page.data.page;
    final title =
        _nonEmpty(pageData['heading']) ??
        _nonEmpty(pageData['title']) ??
        'Flutter Bench';
    final subtitle =
        _nonEmpty(pageData['subtitle']) ?? _nonEmpty(pageData['description']);

    return main_(classes: 'flutterbench-page has-hero', [
      // Title and subtitle beside the illustration.
      section(classes: 'bench-hero', [
        div(classes: 'container bench-hero-inner', [
          div(classes: 'bench-header', [
            h1(classes: 'bench-title', [.text(title)]),
            if (subtitle case final subtitle?)
              p(classes: 'bench-subtitle', [.text(subtitle)]),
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
      const div(classes: 'container', [
        BenchSubnav(activePage: BenchPage.leaderboard),
      ]),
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

  /// Returns [value] trimmed if it's a non-empty string, otherwise `null`.
  static String? _nonEmpty(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
