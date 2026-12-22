// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:html/dom.dart' as html;
import 'package:html/parser.dart' as html;
import 'package:jaspr/server.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/markdown.dart';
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
  group('CodeBlockProcessor', () {
    setUpAll(Jaspr.initializeApp);

    Future<html.DocumentFragment> renderCodeBlock(
      String metadata, {
      String code = 'one\ntwo\nthree\nfour\nfive',
    }) async {
      final page = _createPage(
        content: '```text $metadata\n$code\n```',
      );
      final nodes = const DashMarkdownParser().parsePage(page);
      final processed = await const CodeBlockProcessor(
        defaultTitle: 'Example',
      ).apply(page, nodes);
      final block = processed.single as ComponentNode;
      final rendered = await renderComponent(block.component);
      return html.parseFragment(utf8.decode(rendered.body));
    }

    List<String> lineTexts(html.DocumentFragment block, String selector) => [
      for (final line in block.querySelectorAll(selector)) line.text.trim(),
    ];

    test('highlights single lines and overlapping inclusive ranges', () async {
      final block = await renderCodeBlock(
        'highlightLines="1, 3-4, 4-5" showLineNumbers=10',
      );
      expect(lineTexts(block, '.highlighted-line'), [
        'one',
        'three',
        'four',
        'five',
      ]);
    });

    test('leaves lines unhighlighted without highlightLines', () async {
      final block = await renderCodeBlock('');
      expect(block.querySelectorAll('.highlighted-line'), isEmpty);
    });

    test('marks consecutive and separated additions and removals', () async {
      final block = await renderCodeBlock(
        'diff highlightLines=3-4',
        code: '- one\n- two\n+ three\n+ four\n  five\n- six\n+ seven',
      );
      expect(lineTexts(block, '.removed-line'), ['one', 'two', 'six']);
      expect(lineTexts(block, '.added-line'), ['three', 'four', 'seven']);
      expect(lineTexts(block, '.highlighted-line'), ['three', 'four']);
    });

    test('excludes folding markers from diff line numbers', () async {
      final block = await renderCodeBlock(
        'diff foldable',
        code: '  [*\n  one\n+ two\n  *]\n- three',
      );
      expect(lineTexts(block, '.added-line'), ['two']);
      expect(lineTexts(block, '.removed-line'), ['three']);
    });

    for (final selection in ['3,5-2', '7-10,']) {
      test('rejects malformed highlightLines=$selection', () async {
        await expectLater(
          renderCodeBlock('highlightLines=$selection'),
          throwsA(
            isA<FormatException>()
                .having((e) => e.message, 'message', contains('highlightLines'))
                .having((e) => e.source, 'source', selection),
          ),
        );
      });
    }

    for (final metadata in [
      'highlightLines',
      'highlightLines=',
      'highlightLines=""',
      'highlightLines="   "',
    ]) {
      test('rejects an empty selection in $metadata', () async {
        await expectLater(renderCodeBlock(metadata), throwsArgumentError);
      });
    }

    for (final selection in ['-1', '0', '6', '2,4-6']) {
      test('rejects highlightLines=$selection in a five-line block', () async {
        await expectLater(
          renderCodeBlock('highlightLines=$selection'),
          throwsA(
            isA<ArgumentError>()
                .having((e) => e.name, 'name', 'highlightLines')
                .having((e) => e.invalidValue, 'invalidValue', selection),
          ),
        );
      });
    }

    test('excludes folding markers from the highlight bounds', () async {
      await expectLater(
        renderCodeBlock('foldable highlightLines=3', code: '[*\none\ntwo\n*]'),
        throwsArgumentError,
      );
    });

    test('rejects highlights in an empty code block', () async {
      await expectLater(
        renderCodeBlock('highlightLines=1', code: ''),
        throwsArgumentError,
      );
    });
  });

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

  group('HeaderWrapperExtension', () {
    const nodes = <Node>[
      ElementNode('h2', {'id': 'setup'}, [TextNode('Setup')]),
    ];

    test('wraps headings on every page by default', () async {
      final result = await const HeaderWrapperExtension().apply(
        _createPage(),
        nodes,
      );

      final wrapper = result.single as ElementNode;
      expect(wrapper.attributes['class'], 'header-wrapper');
      expect(wrapper.children?.first, same(nodes.single));
      expect(
        (wrapper.children?.last as ElementNode).attributes['href'],
        '#setup',
      );
    });

    test('only wraps headings under configured pathPrefix', () async {
      const extension = HeaderWrapperExtension(pathPrefix: 'blog/');

      final blogResult = await extension.apply(
        _createPage(path: 'blog/post/index.md', url: '/blog/post'),
        nodes,
      );
      expect(
        (blogResult.single as ElementNode).attributes['class'],
        'header-wrapper',
      );

      final otherResult = await extension.apply(_createPage(), nodes);
      expect(otherResult, same(nodes));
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
