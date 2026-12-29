// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('_tokens.scss declares metric-matched font fallbacks', () {
    final tokensScss = File('lib/_sass/base/_tokens.scss').readAsStringSync();

    for (final family in const [
      'Google Sans Flex Fallback Roboto',
      'Google Sans Flex Fallback Arial',
      'Google Sans Flex Fallback Noto',
      'Google Sans Flex Fallback DejaVu',
      'Google Sans Code Fallback',
    ]) {
      expect(tokensScss, contains("font-family: '$family';"));
    }

    for (final descriptor in const [
      'size-adjust:',
      'ascent-override:',
      'descent-override:',
      'line-gap-override:',
    ]) {
      expect(tokensScss, contains(descriptor));
    }

    expect(
      tokensScss,
      contains(
        "--site-ui-fontFamily: 'Google Sans Flex',\n"
        "      'Google Sans Flex Fallback Roboto',",
      ),
    );
    expect(
      tokensScss,
      contains(
        "--site-body-fontFamily: 'Google Sans Flex',\n"
        "      'Google Sans Flex Fallback Roboto',",
      ),
    );
    expect(
      tokensScss,
      contains(
        "--site-code-fontFamily: 'Google Sans Code', "
        "'Google Sans Code Fallback',",
      ),
    );
  });
}
