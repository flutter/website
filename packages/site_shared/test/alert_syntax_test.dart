// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:site_shared/markdown.dart';
import 'package:test/test.dart';

void main() {
  test('renders alert with inline SVG icon in header', () {
    final html = parseMarkdownToHtml(':::note\nThis is a note\n:::\n');

    expect(html, contains('<aside class="alert alert-info">'));
    expect(html, contains('class="icon"'));
    expect(html, contains('<svg'));
    expect(html, contains('viewBox="0 -960 960 960"'));
    expect(html, contains('<path'));
    expect(html, contains('<span>Note</span>'));
    expect(html, contains('This is a note'));
  });

  test('hides the icon when the title defaults to the type', () {
    final html = parseMarkdownToHtml(':::warning\nBe careful.\n:::\n');

    expect(html, contains('<span class="icon" aria-hidden="true">'));
  });

  test('labels the icon with the type when the title is custom', () {
    final html = parseMarkdownToHtml(
      ':::warning Back up first\nBe careful.\n:::\n',
    );

    expect(
      html,
      contains('<span class="icon" role="img" aria-label="Warning">'),
    );
    expect(html, contains('<span>Back up first</span>'));
  });

  test('hides the icon when a custom title starts with the type', () {
    for (final title in ['Note to package owners', 'note: Read this first']) {
      final html = parseMarkdownToHtml(':::note $title\nBe kind.\n:::\n');

      expect(html, contains('<span class="icon" aria-hidden="true">'));
      expect(html, contains('<span>$title</span>'));
    }
  });

  test('labels the icon when the type is only part of a word', () {
    final html = parseMarkdownToHtml(
      ':::note Notebook support\nUse a notebook.\n:::\n',
    );

    expect(
      html,
      contains('<span class="icon" role="img" aria-label="Note">'),
    );
  });

  test('omits the icon for types without one', () {
    final html = parseMarkdownToHtml(
      ':::secondary Key points\nA summary.\n:::\n',
    );

    expect(html, isNot(contains('class="icon"')));
    expect(html, contains('<span>Key points</span>'));
  });
}
