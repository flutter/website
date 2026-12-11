// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:site_shared/util.dart';
import 'package:site_shared/web_util.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

/// Global scripts converted from JS.
///
/// These are temporary until they can be integrated with their
/// relevant Jaspr components.
void setUpSite() {
  setUpCodeBlockCopyButtons();
  setUpHeadingLinkCopy();
  setUpSearchKeybindings();
  setUpPlatformKeys();
  _setUpToc();
  setUpIdeExplorers();
}

/// Adjusts the behavior of the table of contents (TOC) on the page.
///
/// This function enables a "scrollspy" feature on the TOC,
/// where the active link in the TOC is updated
/// based on the currently visible section in the page.
///
/// Enables a "back to top" button in the TOC header.
void _setUpToc() {
  _setUpTocActiveObserver();
}

void _setUpTocActiveObserver() {
  final headings = web.document.querySelectorAll(
    'article .header-wrapper, '
    'article .stepper .step-title, '
    '#site-content-title',
  );

  // No need to have toc scrollspy if there is only one non-title heading.
  if (headings.length < 2) return;

  final visibleAnchors = <String>{};

  final observer = web.IntersectionObserver(
    ((JSArray<web.IntersectionObserverEntry> entries) {
      for (var i = 0; i < entries.length; i++) {
        final entry = entries[i];
        final heading = entry.target.querySelector('h1, h2, h3');
        final headingId = heading?.id;
        if (headingId == null) continue;

        if (entry.isIntersecting) {
          visibleAnchors.add(headingId);
        } else {
          visibleAnchors.remove(headingId);
        }
      }

      // If the page title is visible, show it instead of the active heading.
      showPageTitle.value = visibleAnchors.contains('document-title');

      final tocLinks = web.document.querySelectorAll(
        '.toc-list .sidenav-item a',
      );
      if (tocLinks.length > 0) {
        var isFirst = true;
        for (var i = 0; i < tocLinks.length; i++) {
          final tocLink = tocLinks.item(i) as web.Element;
          final headingId = tocLink.getAttribute('href')?.substring(1);
          if (headingId == null) continue;

          final sidenavItem = tocLink.closest('.sidenav-item');
          if (sidenavItem == null) continue;

          if (visibleAnchors.contains(headingId)) {
            sidenavItem.classList.add('active');

            if (isFirst) {
              currentPageHeading.value = tocLink.textContent!;
              isFirst = false;
            }
          } else {
            sidenavItem.classList.remove('active');
          }
        }
      }
    }).toJS,
    web.IntersectionObserverInit(rootMargin: '-80px 0px -25% 0px'),
  );

  for (var i = 0; i < headings.length; i++) {
    observer.observe(headings.item(i) as web.Element);
  }
}
