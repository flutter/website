// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../components/flutterbench/bench_subnav.dart';
import '../components/flutterbench/flutterbench_header.dart';
import 'default_layout.dart';

/// The layout for pages under `/flutterbench`, used with
/// `layout: flutterbench` in front matter.
///
/// Adds the shared Flutter Bench body classes and renders a
/// [FlutterBenchHeader] above the page content. The header's title comes from
/// the `heading` or `title` front matter, and its subtitle from `subtitle` or
/// `description`. Pages that render their own hero banner set `hasHero: true`
/// to skip the header.
class FlutterBenchLayout extends DefaultLayout {
  @override
  Pattern get name => 'flutterbench';

  @override
  List<String> get defaultBodyTags => const ['interior', 'flutterbench'];

  @override
  Component buildLayout(Page page, Component child) {
    final pageData = page.data.page;
    if (pageData['hasHero'] == true) {
      return super.buildLayout(page, child);
    }

    final title =
        _nonEmpty(pageData['heading']) ??
        _nonEmpty(pageData['title']) ??
        'Flutter Bench';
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
