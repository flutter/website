// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:site_shared/components/layout/banner.dart';
import 'package:test/test.dart';

void main() {
  group('BannerContent.fromMap', () {
    test('parses text, mobileText, and link', () {
      final banner = BannerContent.fromMap({
        'text': 'Flutter 3.41 is out!',
        'mobileText': '3.41 is out!',
        'link': '/release',
      });

      expect(banner.text, 'Flutter 3.41 is out!');
      expect(banner.mobileText, '3.41 is out!');
      expect(banner.link, '/release');
    });

    test('parses text-only map', () {
      final banner = BannerContent.fromMap({
        'text': 'Check out [the blog](/blog).',
      });

      expect(banner.text, 'Check out [the blog](/blog).');
      expect(banner.mobileText, isNull);
      expect(banner.link, isNull);
    });

    test(
      'throws FormatException when text, mobileText, or link is invalid',
      () {
        expect(() => BannerContent.fromMap({}), throwsFormatException);
        expect(
          () => BannerContent.fromMap({'text': ''}),
          throwsFormatException,
        );
        expect(
          () => BannerContent.fromMap({'text': 'Ok', 'mobileText': ' '}),
          throwsFormatException,
        );
        expect(
          () => BannerContent.fromMap({'text': 'Ok', 'link': 'blog/flutter'}),
          throwsFormatException,
        );
      },
    );
  });
}
