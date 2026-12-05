// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:html/dom.dart' as html;
import 'package:html/parser.dart' as html;
import 'package:jaspr/server.dart';
import 'package:site_shared/components/common/button.dart';
import 'package:site_shared/components/common/material_icon.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/material_symbols.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(Jaspr.initializeApp);

  group('MaterialSymbolData', () {
    test('getMaterialSymbolPath returns valid path data for known icons', () {
      final searchPath = getMaterialSymbolPath('search');
      expect(searchPath, isNotNull);
      expect(searchPath, anyOf(startsWith('M'), startsWith('m')));

      final checkCircleFilled = getMaterialSymbolPath(
        'check_circle',
        filled: true,
      );
      expect(checkCircleFilled, isNotNull);
      expect(checkCircleFilled, anyOf(startsWith('M'), startsWith('m')));
    });

    test('getMaterialSymbolPath returns null for unknown icon', () {
      expect(getMaterialSymbolPath('non_existent_icon_xyz'), isNull);
    });

    test('availableMaterialSymbols contains expected core icons', () {
      expect(
        availableMaterialSymbols,
        containsAll([
          'search',
          'close',
          'menu',
          'arrow_forward',
          'check',
          'info',
          'warning',
          'error',
          'dark_mode',
          'light_mode',
        ]),
      );
    });
  });

  group('MaterialIcon component', () {
    Future<html.Element> renderIcon(MaterialIcon icon) async {
      final result = await renderComponent(icon);
      expect(result.statusCode, 200);
      return html
          .parseFragment(utf8.decode(result.body))
          .querySelector('span.icon')!;
    }

    test('renders span with SVG inside', () async {
      const icon = MaterialIcon('search');
      final result = await renderComponent(icon);
      final html = utf8.decode(result.body);

      expect(html, contains('class="icon"'));
      expect(html, contains('<svg'));
      expect(html, contains('viewBox="0 -960 960 960"'));
      expect(html, contains('aria-hidden="true"'));
      expect(html, contains('<path'));
    });

    test('supports filled variant and custom classes', () async {
      const icon = MaterialIcon(
        'check_circle',
        filled: true,
        classes: ['custom-class'],
      );
      final result = await renderComponent(icon);
      final html = utf8.decode(result.body);

      expect(html, contains('icon custom-class'));
      expect(html, contains('<path'));
    });

    test('supports custom size via --icon-size CSS variable', () async {
      const icon = MaterialIcon('search', size: '1.5rem');
      final result = await renderComponent(icon);
      final html = utf8.decode(result.body);

      expect(html, contains('style="--icon-size: 1.5rem;"'));
    });

    test('uses the explicit label as the image name', () async {
      for (final title in [null, 'Search']) {
        final icon = await renderIcon(
          MaterialIcon('search', label: 'Search Flutter docs', title: title),
        );

        expect(icon.attributes['role'], 'img');
        expect(icon.attributes['aria-label'], 'Search Flutter docs');
        expect(icon.attributes['title'], title);
        expect(icon.attributes['aria-hidden'], isNull);
        expect(icon.querySelector('svg')!.attributes['aria-hidden'], 'true');
      }
    });

    test(
      'uses the title as the image name when the label is missing or blank',
      () async {
        for (final label in [null, '  ']) {
          final icon = await renderIcon(
            MaterialIcon('search', label: label, title: 'Search'),
          );

          expect(icon.attributes['role'], 'img');
          expect(icon.attributes['aria-label'], 'Search');
          expect(icon.attributes['aria-hidden'], isNull);
        }
      },
    );

    test('hides icons with no accessible name', () async {
      for (final decorative in const [
        MaterialIcon('search'),
        MaterialIcon('search', label: ' ', title: ' '),
      ]) {
        final icon = await renderIcon(decorative);

        expect(icon.attributes['aria-hidden'], 'true');
        expect(icon.attributes['role'], isNull);
        expect(icon.attributes['aria-label'], isNull);
      }
    });

    test('MaterialIcon component throws error for unknown icon', () async {
      final result = await renderComponent(
        const MaterialIcon('non_existent_icon_xyz'),
      );
      expect(result.statusCode, 500);
      expect(
        utf8.decode(result.body),
        contains('Material Symbol "non_existent_icon_xyz" not found'),
      );
    });

    test('MaterialIcon.fromAttributes parses attributes', () {
      final icon = MaterialIcon.fromAttributes({
        'id': 'arrow_forward',
        'label': 'Next step',
        'size': '1.5rem',
        'filled': 'true',
        'class': 'my-icon',
      });

      expect(icon.id, 'arrow_forward');
      expect(icon.label, 'Next step');
      expect(icon.size, '1.5rem');
      expect(icon.filled, isTrue);
      expect(icon.classes, ['my-icon']);
    });
  });

  group('Button with MaterialIcon', () {
    test('renders filled icon when style is ButtonStyle.filled', () async {
      const button = Button(
        icon: 'article',
        content: 'Read article',
        style: ButtonStyle.filled,
      );
      final result = await renderComponent(button);
      final html = utf8.decode(result.body);

      final filledPath = getMaterialSymbolPath('article', filled: true);
      expect(filledPath, isNotNull);
      expect(html, contains('d="$filledPath"'));
    });

    test('renders outlined icon by default for text style', () async {
      const button = Button(
        icon: 'article',
        content: 'Read article',
        style: ButtonStyle.text,
      );
      final result = await renderComponent(button);
      final html = utf8.decode(result.body);

      final outlinedPath = getMaterialSymbolPath('article', filled: false);
      expect(outlinedPath, isNotNull);
      expect(html, contains('d="$outlinedPath"'));
    });

    test('allows overriding iconFilled explicitly', () async {
      const button = Button(
        icon: 'article',
        content: 'Read article',
        style: ButtonStyle.filled,
        iconFilled: false,
      );
      final result = await renderComponent(button);
      final html = utf8.decode(result.body);

      final outlinedPath = getMaterialSymbolPath('article', filled: false);
      expect(outlinedPath, isNotNull);
      expect(html, contains('d="$outlinedPath"'));
    });
  });

  group('Alert syntax with SVG icons', () {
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
  });
}
