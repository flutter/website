// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:site_shared/navigation.dart';
import 'package:test/test.dart';

void main() {
  group('PageNavigationEntry', () {
    test('fromData parses path entries', () {
      final entry = PageNavigationEntry.fromData({
        'title': 'Get started',
        'path': '/get-started',
      });

      expect(entry, isNotNull);
      expect(entry!.title, 'Get started');
      expect(entry.url, '/get-started');
      expect(entry.isDivider, isFalse);
    });

    test('fromData parses url entries', () {
      final entry = PageNavigationEntry.fromData({
        'title': 'Overview',
        'url': '/overview',
      });

      expect(entry, isNotNull);
      expect(entry!.title, 'Overview');
      expect(entry.url, '/overview');
      expect(entry.isDivider, isFalse);
    });

    test('fromData parses divider entries', () {
      final entry = PageNavigationEntry.fromData({
        'type': 'divider',
        'title': 'Advanced',
      });

      expect(entry, isNotNull);
      expect(entry!.title, 'Advanced');
      expect(entry.url, isEmpty);
      expect(entry.isDivider, isTrue);
    });

    test('urlFromData extracts either url or path', () {
      expect(PageNavigationEntry.urlFromData({'url': '/a'}), '/a');
      expect(PageNavigationEntry.urlFromData({'path': '/b'}), '/b');
      expect(PageNavigationEntry.urlFromData({'title': 'Nope'}), isNull);
    });
  });

  group('navEntriesFromData', () {
    test('returns empty list for null input', () {
      expect(navEntriesFromData(null), isEmpty);
    });

    test('parses links, headers, dividers, and sections with icons', () {
      final entries = navEntriesFromData([
        {'header': 'Basics'},
        'divider',
        {'title': 'Intro', 'permalink': '/intro', 'icon': 'asterisk'},
        {
          'title': 'Widgets',
          'permalink': '/widgets',
          'expanded': true,
          'hiddenChildren': true,
          'icon': 'widgets',
          'children': [
            {'title': 'Text', 'permalink': '/widgets/text'},
          ],
        },
      ]);

      expect(entries, hasLength(4));
      expect((entries[0] as NavHeader).title, 'Basics');
      expect(entries[1], isA<NavDivider>());
      expect((entries[2] as NavLink).icon, 'asterisk');

      final section = entries[3] as NavSection;
      expect(section.expanded, isTrue);
      expect(section.hiddenChildren, isTrue);
      expect(section.icon, 'widgets');
      expect(section.children, hasLength(1));
    });
  });
}
