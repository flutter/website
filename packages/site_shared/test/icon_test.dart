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
    test('static const IconData provides outlined and filled constants', () {
      expect(
        MaterialSymbols.search.path,
        anyOf(startsWith('M'), startsWith('m')),
      );

      expect(
        MaterialSymbols.check_circle_filled.path,
        anyOf(startsWith('M'), startsWith('m')),
      );
      expect(
        MaterialSymbols.check_circle_filled.path,
        isNot(equals(MaterialSymbols.check_circle.path)),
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
      expect(
        MaterialSymbols.byName('check_circle', filled: true),
        same(MaterialSymbols.check_circle_filled),
      );
      expect(
        MaterialSymbols.byName('search', filled: true),
        same(MaterialSymbols.search),
      );
    });

    test('byName throws for unknown icon', () {
      expect(
        () => MaterialSymbols.byName('non_existent_icon_xyz'),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('Material Symbol "non_existent_icon_xyz" not found'),
          ),
        ),
      );
    });

    test('tryByName returns IconData for known icons', () {
      expect(MaterialSymbols.tryByName('search'), same(MaterialSymbols.search));
      expect(
        MaterialSymbols.tryByName('check_circle', filled: true),
        same(MaterialSymbols.check_circle_filled),
      );
    });

    test('tryByName returns null for unknown icon', () {
      expect(MaterialSymbols.tryByName('non_existent_icon_xyz'), isNull);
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
        MaterialSymbols.check_circle_filled,
        classes: ['custom-class'],
      );
      final result = await renderComponent(icon);
      final html = utf8.decode(result.body);

      expect(html, contains('icon custom-class'));
      expect(
        html,
        contains('d="${MaterialSymbols.check_circle_filled.path}"'),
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
          'id': 'check_circle',
          'label': 'Done',
          'size': '1.5rem',
          'filled': 'true',
          'class': 'my-icon',
        },
        null,
      );

      expect(component, isA<Icon>());
      final icon = component as Icon;
      expect(icon.data, same(MaterialSymbols.check_circle_filled));
      expect(icon.label, 'Done');
      expect(icon.size, '1.5rem');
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
    test('renders provided icon path', () async {
      const button = Button(
        icon: MaterialSymbols.article_filled,
        content: 'Read article',
        style: ButtonStyle.filled,
      );
      final result = await renderComponent(button);
      final html = utf8.decode(result.body);

      expect(html, contains('d="${MaterialSymbols.article_filled.path}"'));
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
  });
}
