// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:dash_site/src/commands/update_icons.dart';
import 'package:test/test.dart';

void main() {
  test('extracts paths in the supported coordinate system', () {
    for (final viewBox in ['0 -960 960 960', '0,-960.0,960,960']) {
      expect(
        materialSymbolPathFromSvg('''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="$viewBox">
  <path d="M0 -960   H960"/>
  <path d="M0 0 V-960"/>
</svg>'''),
        'M0 -960 H960 M0 0 V-960',
        reason: viewBox,
      );
    }
  });

  test('excludes SVGs without path data', () {
    for (final content in ['', '<path/>', '<path d="  "/>']) {
      expect(
        materialSymbolPathFromSvg(
          '<svg viewBox="0 -960 960 960">$content</svg>',
        ),
        isNull,
        reason: content,
      );
    }
  });

  test('excludes paths with a shifted, 24px, or missing view box', () {
    for (final attributes in [
      'viewBox="0 96 960 960"',
      'viewBox="0 0 24 24"',
      'width="24" height="24"',
    ]) {
      expect(
        materialSymbolPathFromSvg('<svg $attributes><path d="M1 1H9"/></svg>'),
        isNull,
        reason: attributes,
      );
    }
  });
}
