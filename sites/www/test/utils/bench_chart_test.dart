// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:flutter_website/src/models/content/flutter_bench.dart';
import 'package:flutter_website/src/utils/bench_chart.dart';
import 'package:test/test.dart';

void main() {
  group('valueFrontier', () {
    test('keeps points that nothing beats on both cost and performance', () {
      final cheapWeak = _point('cheap-weak', x: 1, y: 0.2);
      final cheapStrong = _point('cheap-strong', x: 2, y: 0.5);
      final dominated = _point('dominated', x: 3, y: 0.4);
      final pricyBest = _point('pricy-best', x: 10, y: 0.9);
      final pricyWorse = _point('pricy-worse', x: 20, y: 0.8);

      final frontier = valueFrontier([
        pricyWorse,
        dominated,
        cheapStrong,
        pricyBest,
        cheapWeak,
      ]);

      expect(frontier, [cheapWeak, cheapStrong, pricyBest]);
    });

    test('keeps only the best of points with the same cost', () {
      final worse = _point('worse', x: 5, y: 0.3);
      final better = _point('better', x: 5, y: 0.6);

      expect(valueFrontier([worse, better]), [better]);
    });

    test('drops a costlier point that only ties on performance', () {
      final cheaper = _point('cheaper', x: 1, y: 0.5);
      final costlier = _point('costlier', x: 2, y: 0.5);

      expect(valueFrontier([costlier, cheaper]), [cheaper]);
    });

    test('is empty without points', () {
      expect(valueFrontier(const []), isEmpty);
    });
  });

  group('medianOf', () {
    test('returns the middle value of an odd count', () {
      expect(medianOf([3, 1, 2]), 2);
    });

    test('averages the middle values of an even count', () {
      expect(medianOf([4, 1, 3, 2]), 2.5);
    });

    test('returns null without values', () {
      expect(medianOf(const []), isNull);
    });
  });

  group('LogScale', () {
    test('widens to 1, 2, or 5 × 10ⁿ and maps values logarithmically', () {
      final scale = LogScale.covering(1.48, 38);

      expect(scale.lower, 1);
      expect(scale.upper, 50);
      expect(scale.fractionOf(1), 0);
      expect(scale.fractionOf(50), closeTo(1, 1e-9));
      expect(scale.fractionOf(5), greaterThan(0.4));
      expect(scale.ticks, [1, 2, 5, 10, 20, 50]);
    });

    test('keeps only powers of ten when there are too many ticks', () {
      final scale = LogScale.covering(1.2e6, 3e8);

      expect(scale.ticks, [1e6, 1e7, 1e8]);
    });

    test('still spans a range when every value is the same', () {
      final scale = LogScale.covering(2, 2);

      expect(scale.lower, lessThan(2));
      expect(scale.upper, greaterThan(2));
    });
  });

  group('PercentScale', () {
    test('widens to whole tenths with room on each side', () {
      final scale = PercentScale.covering(0.14, 0.62);

      expect(scale.lower, 0);
      expect(scale.upper, 0.8);
      expect(scale.ticks, [0, 0.2, 0.4, 0.6, 0.8]);
      expect(scale.fractionOf(0.4), closeTo(0.5, 1e-9));
    });

    test('stays within 0 to 1', () {
      final scale = PercentScale.covering(0, 1);

      expect(scale.lower, 0);
      expect(scale.upper, 1);
    });

    test('uses 10% ticks for a narrow range', () {
      final scale = PercentScale.covering(0.8, 0.9);

      expect(scale.ticks, [0.7, 0.8, 0.9, 1]);
    });
  });

  group('chartPointsFor', () {
    test('leaves out entries without baseline metrics', () {
      const entry = BenchComparisonEntry(
        agent: 'Agent',
        model: 'Model',
        reasoningEffort: 'high',
        baselineRun: null,
        enhancedRun: null,
      );

      expect(
        chartPointsFor(
          [entry],
          performance: ChartPerformanceMetric.passAtK,
          cost: ChartCostMetric.cost,
        ),
        isEmpty,
      );
    });
  });

  group('ChartCostMetric.formatTick', () {
    test('formats costs and token counts compactly', () {
      expect(ChartCostMetric.cost.formatTick(5), r'$5');
      expect(ChartCostMetric.cost.formatTick(0.5), r'$0.5');
      expect(ChartCostMetric.tokens.formatTick(2e7), '20M');
      expect(ChartCostMetric.tokens.formatTick(1500), '1.5K');
    });
  });
}

ChartPoint _point(String model, {required double x, required double y}) =>
    ChartPoint(
      entry: BenchComparisonEntry(
        agent: 'Agent',
        model: model,
        reasoningEffort: 'high',
        baselineRun: null,
        enhancedRun: null,
      ),
      x: x,
      y: y,
    );
