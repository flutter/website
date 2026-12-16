// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'dart:math' as math;

import 'package:flutter_website/src/models/content/flutter_bench.dart';
import 'package:flutter_website/src/utils/bench_chart.dart';
import 'package:test/test.dart';

void main() {
  group('ChartTrend', () {
    test('recovers an exact logarithmic relationship', () {
      final points = [
        for (final (index, cost) in [1.0, 2.0, 10.0, 50.0, 200.0].indexed)
          _point('run-$index', x: cost, y: 0.5 + 0.05 * math.log(cost)),
      ];

      final trend = ChartTrend.fit(points)!;

      expect(trend.intercept, closeTo(0.5, 1e-9));
      expect(trend.slope, closeTo(0.05, 1e-9));
      expect(trend.valueAt(math.e), closeTo(0.55, 1e-9));
    });

    test('rises and then flattens on a linear cost axis', () {
      final trend = ChartTrend.fit([
        _point('a', x: 1, y: 0.7),
        _point('b', x: 10, y: 0.85),
        _point('c', x: 100, y: 0.95),
      ])!;

      final earlyGain = trend.valueAt(11) - trend.valueAt(1);
      final lateGain = trend.valueAt(101) - trend.valueAt(91);
      expect(earlyGain, greaterThan(lateGain * 5));
    });

    test('needs at least three points spanning more than one cost', () {
      expect(
        ChartTrend.fit([_point('a', x: 1, y: 0.5), _point('b', x: 2, y: 0.6)]),
        isNull,
      );
      expect(
        ChartTrend.fit([
          for (var i = 0; i < 3; i++) _point('same-$i', x: 5, y: 0.1 * i),
        ]),
        isNull,
      );
    });
  });

  group('costAxisLimit', () {
    test('leaves a run more than twice the next cost off scale', () {
      final points = [
        for (final (index, cost) in [1.0, 20.0, 140.0, 205.0, 477.0].indexed)
          _point('run-$index', x: cost, y: 0.5),
      ];

      expect(costAxisLimit(points), 205);
    });

    test('leaves several outliers off scale when each is far apart', () {
      final points = [
        for (final (index, cost) in [1.0, 2.0, 10.0, 50.0].indexed)
          _point('run-$index', x: cost, y: 0.5),
      ];

      expect(costAxisLimit(points), 2);
    });

    test('keeps every run when costs grow gradually', () {
      final points = [
        for (final (index, cost) in [10.0, 15.0, 25.0, 40.0].indexed)
          _point('run-$index', x: cost, y: 0.5),
      ];

      expect(costAxisLimit(points), 40);
    });
  });

  group('CostScale', () {
    test('starts at zero and widens to whole 1, 2, or 5 × 10ⁿ steps', () {
      final scale = CostScale.covering(476.62);

      expect(scale.upper, 500);
      expect(scale.ticks, [0, 100, 200, 300, 400, 500]);
      expect(scale.fractionOf(0), 0);
      expect(scale.fractionOf(250), 0.5);
    });

    test('picks a 2 × 10ⁿ step when that fits best', () {
      final scale = CostScale.covering(7.472e8);

      expect(scale.step, 2e8);
      expect(scale.upper, 8e8);
    });

    test('handles small values', () {
      final scale = CostScale.covering(0.45);

      expect(scale.step, 0.1);
      expect(scale.upper, closeTo(0.5, 1e-9));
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
