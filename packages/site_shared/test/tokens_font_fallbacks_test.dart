// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('_tokens.scss declares metric-matched font fallbacks by weight', () {
    final tokensScss = File('lib/_sass/base/_tokens.scss').readAsStringSync();
    final normalizedTokens = tokensScss.replaceAll(RegExp(r'\s+'), ' ');

    final fontFaceBlocks = RegExp(
      r'@font-face\s*\{([^}]*)\}',
    ).allMatches(tokensScss).map((m) => m.group(1)!).toList();

    for (final family in const [
      'Google Sans Flex Fallback Roboto',
      'Google Sans Flex Fallback Arial',
      'Google Sans Flex Fallback Noto',
      'Google Sans Flex Fallback DejaVu',
      'Google Sans Code Fallback',
    ]) {
      final blocks = fontFaceBlocks
          .where((block) => block.contains("font-family: '$family';"))
          .toList();

      expect(
        blocks,
        hasLength(greaterThanOrEqualTo(2)),
        reason:
            '$family must declare separate normal and bold @font-face rules',
      );

      final hasBoldBlock = blocks.any(
        (block) =>
            block.contains('font-weight: 600 700;') && block.contains('Bold'),
      );
      expect(
        hasBoldBlock,
        isTrue,
        reason: '$family must define a dedicated bold (600 700) local face',
      );

      for (final block in blocks) {
        expect(
          block,
          isNot(contains('font-weight: 400 700;')),
          reason: '$family must not bind a single local face across 400..700',
        );
        expect(
          block,
          isNot(contains('font-weight: 500 700;')),
          reason: '$family must not bind a single local face across 500..700',
        );
        for (final descriptor in const [
          'size-adjust:',
          'ascent-override:',
          'descent-override:',
          'line-gap-override:',
        ]) {
          expect(block, contains(descriptor));
        }
      }
    }

    expect(
      normalizedTokens,
      contains(
        "--site-ui-fontFamily: 'Google Sans Flex', "
        "'Google Sans Flex Fallback Roboto'",
      ),
    );
    expect(
      normalizedTokens,
      contains(
        "--site-body-fontFamily: 'Google Sans Flex', "
        "'Google Sans Flex Fallback Roboto'",
      ),
    );
    expect(
      normalizedTokens,
      contains(
        "--site-code-fontFamily: 'Google Sans Code', "
        "'Google Sans Code Fallback'",
      ),
    );
  });
}
