// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/seo.dart';
import 'package:test/test.dart';

Page _createPage({
  String path = 'docs/sample.md',
  String url = '/docs/sample',
  Map<String, Object?> data = const {},
}) => Page(
  path: path,
  url: url,
  content: '',
  initialData: data,
  config: const PageConfig(),
  loader: MemoryLoader(pages: const []),
);

void main() {
  group('PageSourceInfoExtension', () {
    test('uses branch from site data with main fallback', () {
      final defaultBranchPage = _createPage(
        data: {
          'page': {'inputPath': './src/content/guide.md'},
          'site': {
            'url': 'https://docs.flutter.dev',
            'repo': {'this': 'https://github.com/flutter/website'},
          },
        },
      );
      expect(
        defaultBranchPage.sourceInfo.sourceUrl,
        'https://github.com/flutter/website/blob/main/src/content/guide.md',
      );

      final customBranchPage = _createPage(
        url: '/docs/guide',
        data: {
          'page': {'inputPath': 'src/content/guide.md'},
          'site': {
            'url': 'https://dart.dev',
            'branch': 'beta',
            'repo': {'this': 'https://github.com/dart-lang/site-www'},
          },
        },
      );
      expect(
        customBranchPage.sourceInfo.sourceUrl,
        'https://github.com/dart-lang/site-www/blob/beta/src/content/guide.md',
      );
      expect(
        customBranchPage.sourceInfo.issueUrl,
        contains('page-url=https://dart.dev/docs/guide'),
      );
    });

    test('omits sourceUrl and page-source query when inputPath is absent', () {
      final noSourcePage = _createPage(
        url: '/custom',
        data: {
          'page': <String, Object?>{},
          'site': {
            'url': 'https://dart.dev',
            'repo': {'this': 'https://github.com/dart-lang/site-www'},
          },
        },
      );
      expect(noSourcePage.sourceInfo.sourceUrl, isNull);
      expect(
        noSourcePage.sourceInfo.issueUrl,
        isNot(contains('page-source=')),
      );
      expect(
        noSourcePage.sourceInfo.issueUrl,
        contains('page-url=https://dart.dev/custom'),
      );
    });
  });
}
