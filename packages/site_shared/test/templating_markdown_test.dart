// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/templating.dart';
import 'package:test/test.dart';

Page _createPage({String content = '', String url = '/test'}) => Page(
  path: 'test.md',
  url: url,
  content: content,
  config: const PageConfig(),
  loader: MemoryLoader(pages: const []),
);

void main() {
  group('CanonicalMarkdownOutput', () {
    final output = CanonicalMarkdownOutput();

    test('normalizes routes', () {
      expect(output.createRoute('/'), '/index.md');
      expect(output.createRoute('/get-started'), '/get-started.md');
      expect(output.createRoute('/get-started/'), '/get-started.md');
      expect(output.createRoute('nested/page/'), '/nested/page.md');
    });
  });

  group('DashTemplateEngine', () {
    test(
      'provides slugify, sortBy, arrayToSentenceString, and custom filters',
      () async {
        final engine = DashTemplateEngine(
          partialDirectoryPath: 'src/_includes',
          configureEnvironment: (env) {
            env.registerFilter(
              'shout',
              (value, _, _) => '$value!'.toUpperCase(),
            );
          },
        );
        final page = _createPage(
          content: '''
{{ "Hello World!" | slugify }}
{% assign sorted = items | sortBy: "order" %}{% for item in sorted %}{{ item.name }}{% endfor %}
{{ words | arrayToSentenceString }}
{{ "hi" | shout }}''',
        );
        page.apply(
          data: {
            'items': [
              {'name': 'b', 'order': 2},
              {'name': 'a', 'order': 1},
            ],
            'words': ['one', 'two', 'three'],
          },
        );

        await engine.render(page, []);

        expect(page.content.trim().split('\n'), [
          'hello-world',
          'ab',
          'one, two, and three',
          'HI!',
        ]);
      },
    );
  });
}
