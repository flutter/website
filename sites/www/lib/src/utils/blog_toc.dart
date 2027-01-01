// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

/// Sets up the table of contents once for the lifetime of a blog post.
void setUpBlogToc() {
  final toc = web.document.querySelector('.blog-toc');
  if (toc == null) return;

  final details = toc.querySelector('details') as web.HTMLDetailsElement?;
  if (details == null) return;

  // Match the sidebar breakpoint in _blog_page.scss.
  final wide = web.window.matchMedia('(min-width: 75rem)');
  void updateLayout() => details.open = wide.matches;
  updateLayout();
  wide.addEventListener('change', updateLayout.toJS);

  final links = toc.querySelectorAll('a[href]');
  final sections = <(web.Element, web.Element)>[];
  for (var i = 0; i < links.length; i++) {
    final link = links.item(i) as web.Element;
    // BlogTableOfContents writes the literal heading ID after the fragment
    // separator. Reading the attribute preserves IDs containing a percent sign.
    final href = link.getAttribute('href')!;
    final separator = href.indexOf('#');
    if (separator == -1) continue;
    final heading = web.document.getElementById(href.substring(separator + 1));
    if (heading != null) sections.add((heading, link));
  }

  // Use the same offset as fragment navigation, including the site header.
  double readingLine() {
    final style = web.window.getComputedStyle(web.document.documentElement!);
    final padding = style.scrollPaddingTop.replaceFirst('px', '');
    // Allow for rounding when the browser scrolls to a fragment.
    return (double.tryParse(padding) ?? 0) + 1;
  }

  var line = readingLine();
  web.Element? current;

  // Scroll only the sidebar, without moving the article or keyboard focus.
  void revealCurrent() {
    final link = current;
    if (link == null || !details.open || !wide.matches) return;
    final bounds = toc.getBoundingClientRect();
    final active = link.getBoundingClientRect();
    if (active.top < bounds.top || active.bottom > bounds.bottom) {
      toc.scrollTop += active.top - bounds.top - bounds.height / 2;
    }
  }

  void updateSection() {
    // Keep the last heading above the reading line active between headings.
    web.Element? next;
    for (final (heading, link) in sections) {
      if (heading.getBoundingClientRect().top > line) break;
      next = link;
    }
    if (next == current) return;
    current?.removeAttribute('aria-current');
    next?.setAttribute('aria-current', 'location');
    current = next;
    revealCurrent();
  }

  void updateViewport() {
    line = readingLine();
    updateSection();
    revealCurrent();
  }

  updateSection();
  web.window.addEventListener('scroll', updateSection.toJS);
  web.window.addEventListener('load', updateViewport.toJS);
  web.window.addEventListener('resize', updateViewport.toJS);
  details.addEventListener('toggle', revealCurrent.toJS);
}
