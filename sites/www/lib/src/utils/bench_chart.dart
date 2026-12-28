// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

/// Data and scales for the Flutter Bench value chart,
/// which plots a performance metric against a cost metric.
library;

import 'dart:math' as math;

import '../models/content/flutter_bench.dart';
import 'bench_format.dart';

/// The performance metrics the value chart can plot on its y-axis.
enum ChartPerformanceMetric {
  avgScore('Avg Result Score (%)'),
  passAtK('Pass@K (%)'),
  passRate('Pass^K (%)');

  const ChartPerformanceMetric(this.label);

  /// The axis and option label.
  final String label;

  /// This metric's value in [metrics], as a fraction from 0 to 1,
  /// or `null` if it's missing.
  double? valueOf(BenchRunMetrics metrics) => switch (this) {
    passAtK => metrics.passAtKRate,
    passRate => metrics.passRate,
    avgScore => metrics.avgScore,
  };

  /// Formats [value] for tooltips and labels.
  String format(double value) => formatPercent(value);
}

/// The cost metrics the value chart can plot on its x-axis.
enum ChartCostMetric {
  cost('Avg Total Cost'),
  tokens('Avg Total Tokens');

  const ChartCostMetric(this.label);

  /// The axis and option label.
  final String label;

  /// This metric's value in [metrics], or `null` if it's missing.
  double? valueOf(BenchRunMetrics metrics) => switch (this) {
    cost => metrics.totalCost,
    tokens => metrics.totalTokens?.toDouble(),
  };

  /// Formats [value] for tooltips.
  String format(double value) => switch (this) {
    cost => formatCost(value),
    tokens => formatTokens(value.round()),
  };

  /// Formats [value] compactly for axis ticks, such as `$5` or `20M`.
  String formatTick(double value) => switch (this) {
    cost => '\$${_compactNumber(value)}',
    tokens => _compactNumber(value),
  };
}

/// One agent and model pairing on the value chart.
final class ChartPoint {
  const ChartPoint({required this.entry, required this.x, required this.y});

  /// The pairing this point represents.
  final BenchComparisonEntry entry;

  /// The cost metric value. Always positive, so it fits a log scale.
  final double x;

  /// The performance metric value, as a fraction from 0 to 1.
  final double y;
}

/// The chart points for [entries], using their baseline metrics.
///
/// Entries missing either value, or with a cost that isn't positive,
/// are left out. The caller can compare lengths to report how many.
List<ChartPoint> chartPointsFor(
  Iterable<BenchComparisonEntry> entries, {
  required ChartPerformanceMetric performance,
  required ChartCostMetric cost,
}) => [
  for (final entry in entries)
    if (entry.baselineMetrics case final metrics?)
      if ((cost.valueOf(metrics), performance.valueOf(metrics))
          case (final double x, final double y) when x > 0)
        ChartPoint(entry: entry, x: x, y: y),
];

/// A trend of performance against cost, of the form
/// `performance = intercept + slope × ln(cost)`.
///
/// Performance tends to rise quickly with the first few dollars and then
/// level off, so the trend is fitted against the logarithm of cost. On a
/// linear cost axis, it draws as a curve that rises and then flattens.
/// The logarithm also limits how much one very expensive run can tilt it.
final class ChartTrend {
  const ChartTrend({required this.intercept, required this.slope});

  /// The least-squares fit of [points], or `null` if there are fewer
  /// than three points or they don't span more than one cost.
  static ChartTrend? fit(List<ChartPoint> points) {
    if (points.length < 3) return null;
    final xs = [for (final point in points) math.log(point.x)];
    final ys = [for (final point in points) point.y];
    final meanX = xs.reduce((a, b) => a + b) / xs.length;
    final meanY = ys.reduce((a, b) => a + b) / ys.length;
    var covariance = 0.0;
    var variance = 0.0;
    for (var i = 0; i < xs.length; i++) {
      covariance += (xs[i] - meanX) * (ys[i] - meanY);
      variance += (xs[i] - meanX) * (xs[i] - meanX);
    }
    if (variance == 0) return null;
    final slope = covariance / variance;
    return ChartTrend(intercept: meanY - slope * meanX, slope: slope);
  }

  /// The performance where the trend crosses `ln(cost) = 0`, at a cost of 1.
  final double intercept;

  /// How much performance changes each time cost multiplies by e.
  final double slope;

  /// The trend's performance at [cost], which must be positive.
  double valueAt(double cost) => intercept + slope * math.log(cost);
}

/// The largest cost the chart shows to scale.
///
/// One extremely expensive run would otherwise squeeze every other run
/// into the left edge of a linear axis. Working down from the most
/// expensive run, a run is left off scale while it costs more than
/// [outlierRatio] times the next most expensive one. The limit is the
/// most expensive run that remains.
double costAxisLimit(List<ChartPoint> points, {double outlierRatio = 2}) {
  assert(points.isNotEmpty);
  final costs = [for (final point in points) point.x]..sort();
  var last = costs.length - 1;
  while (last > 0 && costs[last] > costs[last - 1] * outlierRatio) {
    last--;
  }
  return costs[last];
}

/// A linear scale for the cost axis, from zero.
final class CostScale {
  /// Creates a scale from 0 to [max], widened to a whole number of
  /// 1, 2, or 5 × 10ⁿ steps, aiming for about five ticks.
  factory CostScale.covering(double max) {
    assert(max > 0);
    final step = _niceStep(max / _targetTickCount);
    return CostScale._((max / step).ceil() * step, step);
  }

  const CostScale._(this.upper, this.step);

  static const _targetTickCount = 5;

  /// The largest value on the scale. The smallest is always 0.
  final double upper;

  /// The distance between ticks.
  final double step;

  /// Where [value] falls on the scale, from 0 at zero to 1 at [upper].
  double fractionOf(double value) => value / upper;

  /// Tick values from 0 to [upper], [step] apart.
  List<double> get ticks => [
    for (var i = 0; i * step <= upper * (1 + 1e-9); i++) i * step,
  ];
}

/// A linear scale for the performance axis, in fractions from 0 to 1.
final class PercentScale {
  /// Creates a scale covering [min] to [max],
  /// widened to whole tenths and kept within 0 to 1.
  factory PercentScale.covering(double min, double max) {
    var lower = math.max(0.0, (min * 10).floor() / 10 - 0.1);
    var upper = math.min(1.0, (max * 10).ceil() / 10 + 0.1);
    if (upper - lower < 0.2) {
      lower = math.max(0.0, lower - 0.1);
      upper = math.min(1.0, upper + 0.1);
    }
    return PercentScale._(_roundTenth(lower), _roundTenth(upper));
  }

  const PercentScale._(this.lower, this.upper);

  /// The smallest value on the scale.
  final double lower;

  /// The largest value on the scale.
  final double upper;

  /// Where [value] falls on the scale, from 0 at [lower] to 1 at [upper].
  double fractionOf(double value) => (value - lower) / (upper - lower);

  /// Tick values every 10%, or every 20% when the scale spans more than half.
  List<double> get ticks {
    final step = upper - lower > 0.5 ? 0.2 : 0.1;
    return [
      for (var value = lower; value <= upper + 1e-9; value += step)
        _roundTenth(value),
    ];
  }
}

double _roundTenth(double value) => (value * 10).roundToDouble() / 10;

/// The smallest 1, 2, or 5 × 10ⁿ value that's at least [value].
double _niceStep(double value) {
  final magnitude = math
      .pow(10, (math.log(value) / math.ln10).floor())
      .toDouble();
  for (final multiple in const [1, 2, 5, 10]) {
    if (multiple * magnitude >= value * (1 - 1e-9)) {
      return multiple * magnitude;
    }
  }
  return 10 * magnitude;
}

/// Formats [value] with a K, M, or B suffix, dropping a trailing `.0`.
String _compactNumber(double value) {
  final (scaled, suffix) = switch (value.abs()) {
    >= 1e9 => (value / 1e9, 'B'),
    >= 1e6 => (value / 1e6, 'M'),
    >= 1e3 => (value / 1e3, 'K'),
    _ => (value, ''),
  };
  final text = scaled >= 10 || scaled == scaled.roundToDouble()
      ? scaled.round().toString()
      : scaled.toStringAsFixed(1);
  return '$text$suffix';
}
