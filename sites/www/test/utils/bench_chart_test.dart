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

  group('costAxisLimit', () {
    test('covers most runs and leaves outliers off scale', () {
      final points = [
        for (final (index, cost) in [1, 2, 3, 4, 5, 6, 7, 8, 9, 200].indexed)
          _point('run-$index', x: cost.toDouble(), y: 0.5),
      ];

      // The 80th percentile is $8.
      expect(costAxisLimit(points), closeTo(8.8, 1e-9));
    });

    test('never exceeds the most expensive run', () {
      final points = [
        _point('cheap', x: 1, y: 0.2),
        _point('mid', x: 2, y: 0.3),
        _point('pricy', x: 50, y: 0.9),
      ];

      expect(costAxisLimit(points), 50);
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
