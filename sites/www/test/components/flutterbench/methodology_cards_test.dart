// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:flutter_website/src/components/flutterbench/methodology_cards.dart';
import 'package:test/test.dart';

void main() {
  group('ScoreDimensions', () {
    test('parses weight segments from attributes', () {
      final dimensions = ScoreDimensions.fromAttrs(
        const {'weights': 'Outcome:65:outcome,Quality:35:quality'},
        null,
      );

      expect(dimensions.weights, [
        (label: 'Outcome', percent: 65, category: 'outcome'),
        (label: 'Quality', percent: 35, category: 'quality'),
      ]);
    });

    test('defaults the category to outcome', () {
      final dimensions = ScoreDimensions.fromAttrs(
        const {'weights': 'Outcome:100'},
        null,
      );

      expect(dimensions.weights, [
        (label: 'Outcome', percent: 100, category: 'outcome'),
      ]);
    });

    test('skips malformed and non-positive segments', () {
      final dimensions = ScoreDimensions.fromAttrs(
        const {'weights': 'Outcome,Quality:abc,Zero:0,Kept:40:quality'},
        null,
      );

      expect(dimensions.weights, [
        (label: 'Kept', percent: 40, category: 'quality'),
      ]);
    });

    test('has no segments without a weights attribute', () {
      expect(ScoreDimensions.fromAttrs(const {}, null).weights, isEmpty);
    });
  });
}
