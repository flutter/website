// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

/// Display formatting for Flutter Bench metrics.
///
/// Metrics arrive pre-aggregated in the results file,
/// so this file only handles presentation.
/// Every formatter returns [missingValue] for `null` input,
/// such as a missing variant run or unavailable pricing.
library;

/// The placeholder shown when a value isn't available.
const String missingValue = '—';

/// Formats a fraction from 0 to 1 as a percentage, such as `85.4%`.
String formatPercent(double? fraction, {int decimals = 1}) => fraction == null
    ? missingValue
    : '${(fraction * 100).toStringAsFixed(decimals)}%';

/// Formats a score with its 95% confidence interval,
/// such as `85.4% ± 1.2%`.
///
/// Both [mean] and [ci95], the interval's half-width,
/// are fractions from 0 to 1.
/// If [ci95] is `null`, formats only the score.
String formatScoreWithCi(double? mean, double? ci95) {
  if (mean == null) return missingValue;
  final score = formatPercent(mean);
  if (ci95 == null) return score;
  return '$score ± ${(ci95 * 100).toStringAsFixed(1)}%';
}

/// Formats a token count with thousands separators, such as `1,234,567`.
String formatTokens(int? tokens) {
  if (tokens == null) return missingValue;
  final digits = tokens.abs().toString();
  final buffer = StringBuffer(tokens < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Formats a cost in USD rounded to cents, such as `$1.48`.
String formatCost(double? cost) =>
    cost == null ? missingValue : '\$${cost.toStringAsFixed(2)}';

/// Formats a pass count out of a total, such as `3/4`.
String formatFraction(int count, int total) => '$count/$total';

/// Formats a delta with an explicit sign, such as `+15.2%`.
String formatDelta(double? delta, {String suffix = '%', int decimals = 1}) {
  if (delta == null) return missingValue;
  final prefix = delta >= 0.0 ? '+' : '';
  return '$prefix${delta.toStringAsFixed(decimals)}$suffix';
}
