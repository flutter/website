// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../components/flutterbench/bench_subnav.dart';
import '../components/flutterbench/flutterbench_header.dart';
import '../components/sections/cta_section.dart';
import 'default_layout.dart';

/// The layout for pages under `/flutterbench`, used with
/// `layout: flutterbench` in front matter.
///
/// Adds the shared Flutter Bench body classes, renders a
/// [FlutterBenchHeader] above the page content, and ends with the site's
/// "Get started" call to action.
/// The header's title comes from the `heading` front matter
/// (defaulting to "Flutter Bench"),
/// and its subtitle from `subtitle` or `description`.
class FlutterBenchLayout extends DefaultLayout {
  @override
  Pattern get name => 'flutterbench';

  @override
  List<String> get defaultBodyTags => const ['interior', 'flutterbench'];

  @override
  Component buildLayout(Page page, Component child) {
    final pageData = page.data.page;
    final title = _nonEmpty(pageData['heading']) ?? 'Flutter Bench';
    final subtitle =
        _nonEmpty(pageData['subtitle']) ?? _nonEmpty(pageData['description']);

    return super.buildLayout(
      page,
      .fragment([
        FlutterBenchHeader(
          title: title,
          subtitle: subtitle,
          activePage: BenchPage.fromUrl(page.url),
        ),
        child,
        const CTASection(),
      ]),
    );
  }

  /// Returns [value] trimmed if it's a non-empty string, otherwise `null`.
  static String? _nonEmpty(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
