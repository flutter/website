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
  passAtK('Pass@K (%)'),
  passRate('Pass^K (%)'),
  avgScore('Avg Result Score (%)');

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

/// The points that no other point beats on both cost and performance,
/// ordered from cheapest to most expensive.
///
/// A point is on the frontier if every cheaper point performs worse.
/// Of points with the same cost, only the best performer can be on it.
List<ChartPoint> valueFrontier(Iterable<ChartPoint> points) {
  final sorted = [...points]
    ..sort((a, b) {
      final byCost = a.x.compareTo(b.x);
      return byCost != 0 ? byCost : b.y.compareTo(a.y);
    });

  final frontier = <ChartPoint>[];
  var best = double.negativeInfinity;
  for (final point in sorted) {
    if (point.y > best) {
      frontier.add(point);
      best = point.y;
    }
  }
  return frontier;
}

/// The median of [values], or `null` if there are none.
double? medianOf(Iterable<double> values) {
  final sorted = [...values]..sort();
  if (sorted.isEmpty) return null;
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[middle]
      : (sorted[middle - 1] + sorted[middle]) / 2;
}

/// A logarithmic scale for the cost axis.
///
/// Cost and token totals span an order of magnitude or more,
/// so a log scale keeps cheap runs from bunching up.
final class LogScale {
  /// Creates a scale covering [min] to [max], both positive,
  /// widened to the nearest 1, 2, or 5 × 10ⁿ on each side.
  factory LogScale.covering(double min, double max) {
    assert(min > 0 && max >= min);
    var lower = _niceBelow(min);
    var upper = _niceAbove(max);
    if (lower == upper) {
      lower = _niceBelow(lower * 0.99);
      upper = _niceAbove(upper * 1.01);
    }
    return LogScale._(lower, upper);
  }

  const LogScale._(this.lower, this.upper);

  /// The smallest value on the scale.
  final double lower;

  /// The largest value on the scale.
  final double upper;

  /// Where [value] falls on the scale, from 0 at [lower] to 1 at [upper].
  double fractionOf(double value) =>
      (_log10(value) - _log10(lower)) / (_log10(upper) - _log10(lower));

  /// Tick values from [lower] to [upper]:
  /// 1, 2, and 5 × 10ⁿ, or only powers of ten if that's too many.
  List<double> get ticks {
    final all = [
      for (final value in _niceSteps(lower, upper))
        if (value >= lower && value <= upper) value,
    ];
    if (all.length <= 6) return all;
    return [
      for (final value in all)
        if (_isPowerOfTen(value)) value,
    ];
  }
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

double _log10(double value) => math.log(value) / math.ln10;

bool _isPowerOfTen(double value) {
  final exponent = _log10(value);
  return (exponent - exponent.roundToDouble()).abs() < 1e-9;
}

double _roundTenth(double value) => (value * 10).roundToDouble() / 10;

/// The 1, 2, and 5 × 10ⁿ values from the decade below [lower]
/// to the decade above [upper].
Iterable<double> _niceSteps(double lower, double upper) sync* {
  final first = _log10(lower).floor();
  final last = _log10(upper).ceil();
  for (var exponent = first; exponent <= last; exponent++) {
    final decade = math.pow(10, exponent).toDouble();
    for (final multiple in const [1, 2, 5]) {
      yield multiple * decade;
    }
  }
}

double _niceBelow(double value) => _niceSteps(
  value,
  value,
).lastWhere((step) => step <= value * (1 + 1e-9));

double _niceAbove(double value) => _niceSteps(
  value,
  value * 10,
).firstWhere((step) => step >= value * (1 - 1e-9));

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
