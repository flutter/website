// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

@TestOn('browser')
library;

import 'package:flutter_website/src/utils/blog_toc.dart';
import 'package:test/test.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

void main() {
  test('ignores a table without a disclosure', () {
    final toc = web.document.createElement('nav')..className = 'blog-toc';
    web.document.body!.appendChild(toc);
    addTearDown(() => web.document.body!.removeChild(toc));

    setUpBlogToc();
  });

  test('tracks the current section between headings in both directions', () {
    final post = web.document.createElement('div')
      ..innerHTML =
          '''
<nav class="blog-toc"><details><summary>Contents</summary>
<a href="#first">First</a><a href="#100%-done">Nested</a></details></nav>
<h2 id="first" style="height: 200vh">First</h2>
<h3 id="100%-done" style="height: 200vh">Nested</h3>
'''
              .toJS;
    web.document.body!.appendChild(post);
    addTearDown(() => web.document.body!.removeChild(post));
    // Simulate opening the page already scrolled to a fragment.
    web.document.getElementById('100%-done')!.scrollIntoView();
    setUpBlogToc();
    expect(
      post.querySelector('[aria-current="location"]')?.getAttribute('href'),
      '#100%-done',
    );

    void checkSection(String id, int offset) {
      final heading = web.document.getElementById(id)!;
      web.window.scrollBy(0.toJS, heading.getBoundingClientRect().top + offset);
      web.window.dispatchEvent(web.Event('scroll'));
      final active = post.querySelectorAll('[aria-current="location"]');
      expect(active.length, 1);
      expect((active.item(0) as web.Element).getAttribute('href'), '#$id');
    }

    checkSection('first', 100);
    checkSection('100%-done', 0);
    checkSection('first', 200);
  });
}
