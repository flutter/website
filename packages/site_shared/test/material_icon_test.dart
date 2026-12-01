// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:html/dom.dart' as html;
import 'package:html/parser.dart' as html;
import 'package:jaspr/server.dart';
import 'package:site_shared/components/common/button.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/material_symbols.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(Jaspr.initializeApp);

  group('MaterialSymbols', () {
    test('static const IconData provides outlined and filled paths', () {
      expect(
        MaterialSymbols.search.path(),
        anyOf(startsWith('M'), startsWith('m')),
      );

      final checkCircleFilled = MaterialSymbols.check_circle.path(filled: true);
      expect(checkCircleFilled, anyOf(startsWith('M'), startsWith('m')));
      expect(
        checkCircleFilled,
        isNot(equals(MaterialSymbols.check_circle.path())),
      );
    });

    test('byName returns IconData for known icons', () {
      expect(MaterialSymbols.byName('search'), same(MaterialSymbols.search));
      expect(MaterialSymbols.byName('close'), same(MaterialSymbols.close));
      expect(MaterialSymbols.byName('menu'), same(MaterialSymbols.menu));
      expect(
        MaterialSymbols.byName('arrow_forward'),
        same(MaterialSymbols.arrow_forward),
      );
      expect(MaterialSymbols.byName('10k'), same(MaterialSymbols.icon_10k));
    });

    test('byName returns null for unknown icon', () {
      expect(MaterialSymbols.byName('non_existent_icon_xyz'), isNull);
    });
  });

  group('Icon component', () {
    Future<html.Element> renderIcon(Icon icon) async {
      final result = await renderComponent(icon);
      expect(result.statusCode, 200);
      return html
          .parseFragment(utf8.decode(result.body))
          .querySelector('span.icon')!;
    }

    test('renders span with SVG inside', () async {
      const icon = Icon(MaterialSymbols.search);
      final result = await renderComponent(icon);
      final html = utf8.decode(result.body);

      expect(html, contains('class="icon"'));
      expect(html, contains('<svg'));
      expect(html, contains('viewBox="0 -960 960 960"'));
      expect(html, contains('aria-hidden="true"'));
      expect(html, contains('<path'));
    });

    test('supports filled variant and custom classes', () async {
      const icon = Icon(
        MaterialSymbols.check_circle,
        filled: true,
        classes: ['custom-class'],
      );
      final result = await renderComponent(icon);
      final html = utf8.decode(result.body);

      expect(html, contains('icon custom-class'));
      expect(
        html,
        contains('d="${MaterialSymbols.check_circle.path(filled: true)}"'),
      );
    });

    test('supports custom size via --icon-size CSS variable', () async {
      const icon = Icon(MaterialSymbols.search, size: '1.5rem');
      final result = await renderComponent(icon);
      final html = utf8.decode(result.body);

      expect(html, contains('style="--icon-size: 1.5rem;"'));
    });

    test('uses the explicit label as the image name', () async {
      for (final title in [null, 'Search']) {
        final icon = await renderIcon(
          Icon(
            MaterialSymbols.search,
            label: 'Search Flutter docs',
            title: title,
          ),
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
            Icon(MaterialSymbols.search, label: label, title: 'Search'),
          );

          expect(icon.attributes['role'], 'img');
          expect(icon.attributes['aria-label'], 'Search');
          expect(icon.attributes['aria-hidden'], isNull);
        }
      },
    );

    test('hides icons with no accessible name', () async {
      for (final decorative in const [
        Icon(MaterialSymbols.search),
        Icon(MaterialSymbols.search, label: ' ', title: ' '),
      ]) {
        final icon = await renderIcon(decorative);

        expect(icon.attributes['aria-hidden'], 'true');
        expect(icon.attributes['role'], isNull);
        expect(icon.attributes['aria-label'], isNull);
      }
    });

    test('IconMarkdownComponent matches lowercase and mixed-case tags', () {
      const component = IconMarkdownComponent();
      expect(component.pattern.matchAsPrefix('icon'), isNotNull);
      expect(component.pattern.matchAsPrefix('Icon'), isNotNull);
      expect(component.pattern.allMatches('IconButton'), isEmpty);
      expect(component.pattern.allMatches('Favicon'), isEmpty);
    });

    test('IconMarkdownComponent parses attributes', () {
      final component = const IconMarkdownComponent().apply(
        'Icon',
        {
          'id': 'arrow_forward',
          'label': 'Next step',
          'size': '1.5rem',
          'filled': 'true',
          'class': 'my-icon',
        },
        null,
      );

      expect(component, isA<Icon>());
      final icon = component as Icon;
      expect(icon.data, same(MaterialSymbols.arrow_forward));
      expect(icon.label, 'Next step');
      expect(icon.size, '1.5rem');
      expect(icon.filled, isTrue);
      expect(icon.classes, ['my-icon']);
    });

    test('IconMarkdownComponent throws error for unknown icon', () {
      expect(
        () => const IconMarkdownComponent().apply(
          'Icon',
          {'id': 'non_existent_icon_xyz'},
          null,
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('Material Symbol "non_existent_icon_xyz" not found'),
          ),
        ),
      );
    });
  });

  group('Button with Icon', () {
    test('renders filled icon when style is ButtonStyle.filled', () async {
      const button = Button(
        icon: MaterialSymbols.article,
        content: 'Read article',
        style: ButtonStyle.filled,
      );
      final result = await renderComponent(button);
      final html = utf8.decode(result.body);

      final filledPath = MaterialSymbols.article.path(filled: true);
      expect(html, contains('d="$filledPath"'));
    });

    test('renders outlined icon by default for text style', () async {
      const button = Button(
        icon: MaterialSymbols.article,
        content: 'Read article',
        style: ButtonStyle.text,
      );
      final result = await renderComponent(button);
      final html = utf8.decode(result.body);

      final outlinedPath = MaterialSymbols.article.path();
      expect(html, contains('d="$outlinedPath"'));
    });

    test('allows overriding iconFilled explicitly', () async {
      const button = Button(
        icon: MaterialSymbols.article,
        content: 'Read article',
        style: ButtonStyle.filled,
        iconFilled: false,
      );
      final result = await renderComponent(button);
      final html = utf8.decode(result.body);

      final outlinedPath = MaterialSymbols.article.path();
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
