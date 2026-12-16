// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/page_extensions.dart';
import 'package:test/test.dart';

Page _createPage({
  String path = 'docs/sample.md',
  String url = '/docs/sample',
  String content = '',
  Map<String, Object?> data = const {},
}) => Page(
  path: path,
  url: url,
  content: content,
  initialData: data,
  config: const PageConfig(),
  loader: MemoryLoader(pages: const []),
);

void main() {
  group('GlossaryLinkProcessor', () {
    test('wraps matching glossary links for configured glossaryUrl', () async {
      final page = _createPage()
        ..apply(
          data: {
            'glossary': [
              {
                'term': 'Widget',
                'short_description': 'A description of part of a UI.',
              },
            ],
          },
        );
      const nodes = <Node>[
        ElementNode(
          'a',
          {'href': '/reference/glossary#widget'},
          [TextNode('widget')],
        ),
        ElementNode(
          'a',
          {'href': '/resources/glossary#widget'},
          [TextNode('ignored')],
        ),
      ];

      final processed = await const GlossaryLinkProcessor(
        glossaryUrl: '/reference/glossary',
      ).apply(page, nodes);

      expect(processed[0], isA<ComponentNode>());
      expect(processed[1], isA<ElementNode>());
    });
  });

  group('TutorialNavigationExtension', () {
    test('attaches navigation metadata under configured pathPrefix', () async {
      final tutorialPage =
          _createPage(
            path: 'learn/pathway/step1.md',
            url: '/learn/pathway/step1',
          )..apply(
            data: {
              'page': {},
              'tutorial': {
                'title': 'Pathway',
                'url': '/learn/pathway',
                'units': [
                  {
                    'title': 'Start',
                    'chapters': [
                      {'title': 'Step 1', 'url': '/learn/pathway/step1'},
                      {'title': 'Step 2', 'url': '/learn/pathway/step2'},
                    ],
                  },
                ],
              },
            },
          );

      const nodes = <Node>[TextNode('hello')];
      final result = await const TutorialNavigationExtension(
        pathPrefix: 'learn/pathway/',
      ).apply(tutorialPage, nodes);

      expect(result, same(nodes));
      expect(tutorialPage.data.page['next'], {
        'title': 'Step 2',
        'path': '/learn/pathway/step2',
      });
    });
  });
}
