// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:site_shared/markdown.dart';
import 'package:test/test.dart';

void main() {
  test('renders aside with inline SVG icon in header', () {
    final html = parseMarkdownToHtml(':::note\nThis is a note\n:::\n');

    expect(html, contains('<aside class="aside aside-info">'));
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

  test('supports each type by its ID', () {
    const defaultTitles = {
      'experimental': 'Experimental',
      'note': 'Note',
      'flutter-note': 'Flutter note',
      'version-note': 'Version note',
      'tip': 'Tip',
      'recommend': 'Recommended',
      'important': 'Important',
      'warning': 'Warning',
      'caution': 'Caution',
    };

    for (final MapEntry(key: id, value: title) in defaultTitles.entries) {
      final html = parseMarkdownToHtml(':::$id\nSome content.\n:::\n');

      expect(html, contains('<span>$title</span>'), reason: id);
    }
  });

  test('omits the header for types without a default title', () {
    final html = parseMarkdownToHtml(':::secondary\nA summary.\n:::\n');

    expect(html, contains('<aside class="aside aside-secondary">'));
    expect(html, isNot(contains('aside-header')));
  });

  test('throws for unknown types', () {
    expect(
      () => parseMarkdownToHtml(':::unknown\nSome content.\n:::\n'),
      throwsArgumentError,
    );
  });

  test('throws for asides without a closing line', () {
    for (final markdown in [
      ':::note Unclosed\nSome content.\n\n## Next section\n',
      '1. A step.\n\n   :::note Unclosed\n   Some content.\n\n1. Next step.\n',
    ]) {
      expect(
        () => parseMarkdownToHtml(markdown),
        throwsA(
          isFormatException
              .having((e) => e.message, 'message', contains('closing `:::`'))
              .having((e) => e.source, 'source', ':::note Unclosed'),
        ),
        reason: markdown,
      );
    }
  });

  test('throws for asides that contain another aside', () {
    for (final markdown in [
      ':::note Outer\nSome content.\n\n:::tip Inner\nA tip.\n:::\n:::\n',
      ':::note Outer\nSome content.\n\n:::tip Inner\nA tip.\n:::\n',
      ':::note Outer\n- An item.\n\n  :::tip Inner\n  A tip.\n  :::\n:::\n',
    ]) {
      expect(
        () => parseMarkdownToHtml(markdown),
        throwsA(
          isFormatException
              .having(
                (e) => e.message,
                'message',
                allOf(contains("can't be nested"), contains('`:::tip Inner`')),
              )
              .having((e) => e.source, 'source', ':::note Outer'),
        ),
        reason: markdown,
      );
    }
  });

  test('parses Markdown and document link references in the title', () {
    final html = parseMarkdownToHtml(
      ':::tip Use `dart` from [Dart][]\nSome content.\n:::\n\n'
      '[Dart]: https://dart.dev\n',
    );

    expect(html, contains('<code>dart</code>'));
    expect(html, contains('<a href="https://dart.dev">Dart</a>'));
  });
}
