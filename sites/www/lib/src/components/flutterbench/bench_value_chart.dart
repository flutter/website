// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'dart:math' as math;

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../models/content/flutter_bench.dart';
import '../../utils/bench_chart.dart';
import '../../utils/bench_format.dart';

/// A scatter chart of a performance metric against a cost metric,
/// one point per agent and model pairing, that shows which runs are
/// good value.
///
/// A faint trend curve shows the typical performance for the cost,
/// so readers can see which runs do better or worse than typical without
/// the chart singling any out. Corner labels point toward more efficient
/// (top left) and less efficient (bottom right) results. Both axes are
/// linear, and the cost axis starts at zero.
///
/// The grid and trend curve are an SVG stretched to the plot
/// area. The points, labels, and tooltip are HTML on top of it, so points
/// are focusable buttons and text stays crisp at any size.
class BenchValueChart extends StatefulComponent {
  const BenchValueChart({
    required this.entries,
    required this.onPointSelected,
    this.providerLogos = const {},
    super.key,
  });

  /// The pairings to plot, already filtered.
  final List<BenchComparisonEntry> entries;

  /// Called when the user selects a point, to open its details.
  final ValueChanged<BenchComparisonEntry> onPointSelected;

  /// Logo image URLs keyed by lowercase model provider, such as `google`.
  final Map<String, String> providerLogos;

  @override
  State<BenchValueChart> createState() => _BenchValueChartState();
}

class _BenchValueChartState extends State<BenchValueChart> {
  ChartPerformanceMetric _performance = ChartPerformanceMetric.avgScore;
  ChartCostMetric _cost = ChartCostMetric.cost;

  /// The [BenchComparisonEntry.displayKey] of the point with a tooltip.
  String? _activeKey;

  @override
  Component build(BuildContext context) {
    final points = chartPointsFor(
      component.entries,
      performance: _performance,
      cost: _cost,
    );
    final excludedCount = component.entries.length - points.length;

    return section(classes: 'bench-value-chart', [
      div(classes: 'chart-header', [
        const h2(classes: 'bench-section-title', [
          .text('Performance vs. cost'),
        ]),
        div(classes: 'chart-axis-pickers', [
          _picker<ChartPerformanceMetric>(
            id: 'bench-chart-performance',
            labelText: 'Performance:',
            options: ChartPerformanceMetric.values,
            selected: _performance,
            labelOf: (metric) => metric.label,
            onChanged: (metric) => setState(() => _performance = metric),
          ),
          const span(classes: 'chart-axis-vs', [.text('vs')]),
          _picker<ChartCostMetric>(
            id: 'bench-chart-cost',
            labelText: 'Cost:',
            options: ChartCostMetric.values,
            selected: _cost,
            labelOf: (metric) => metric.label,
            onChanged: (metric) => setState(() => _cost = metric),
          ),
        ]),
      ]),
      const p(classes: 'chart-intro', [
        .text(
          'Cost is for one run through the benchmark: '
          'one attempt at each task. '
          'The gray curve shows the typical performance for the cost.',
        ),
      ]),
      if (points.isEmpty)
        p(classes: 'chart-empty', [
          .text('No runs have ${_cost.label.toLowerCase()} data yet.'),
        ])
      else
        _plot(points),
      if (excludedCount > 0 && points.isNotEmpty)
        p(classes: 'chart-note', [
          .text(
            '$excludedCount '
            '${excludedCount == 1 ? 'run' : 'runs'} without '
            '${_cost.label.toLowerCase()} data '
            "${excludedCount == 1 ? "isn't" : "aren't"} shown.",
          ),
        ]),
    ]);
  }

  Component _plot(List<ChartPoint> points) {
    // Very expensive runs are pinned beyond the right edge, off scale,
    // so they don't squeeze everything else into the left edge.
    final xScale = CostScale.covering(costAxisLimit(points));
    bool isOffScale(ChartPoint point) => point.x > xScale.upper;
    final offScaleCount = points.where(isOffScale).length;
    final yScale = PercentScale.covering(
      points.map((point) => point.y).reduce(math.min),
      points.map((point) => point.y).reduce(math.max),
    );
    final trend = ChartTrend.fit(points);

    // Positions as percentages of the plot area, with y measured from the top.
    double left(double x) => xScale.fractionOf(x) * 100;
    double top(double y) => (1 - yScale.fractionOf(y)) * 100;
    String position(ChartPoint point) {
      final x = isOffScale(point)
          ? 'calc(100% + $_offScaleOffset)'
          : _pct(left(point.x));
      return 'left: $x; top: ${_pct(top(point.y))};';
    }

    // The trend, sampled from the cheapest run to the end of the scale.
    // Samples are spaced evenly on a log scale, so they're dense where the
    // curve bends at low cost and it draws smoothly. Positions are clamped
    // to the plot, so it never leaves the frame.
    final trendPoints = <({double left, double top})>[];
    if (trend != null) {
      final start = points.map((point) => point.x).reduce(math.min);
      final ratio = xScale.upper / start;
      const samples = 96;
      for (var i = 0; i <= samples; i++) {
        final x = start * math.pow(ratio, i / samples);
        trendPoints.add((
          left: left(x),
          top: top(trend.valueAt(x)).clamp(0, 100).toDouble(),
        ));
      }
    }

    final active = [
      for (final point in points)
        if (point.entry.displayKey == _activeKey) point,
    ].firstOrNull;

    final chart = figure(
      classes: [
        'chart-figure',
        if (offScaleCount > 0) 'has-off-scale',
      ].join(' '),
      [
        div(classes: 'chart-y-label', [.text(_performance.label)]),
        div(
          classes: 'chart-y-ticks',
          attributes: const {'aria-hidden': 'true'},
          [
            for (final tick in yScale.ticks)
              span(
                classes: 'chart-tick',
                attributes: {'style': 'top: ${_pct(top(tick))};'},
                [.text(formatPercent(tick, decimals: 0))],
              ),
          ],
        ),
        div(classes: 'chart-plot', [
          svg(
            viewBox: '0 0 100 100',
            classes: 'chart-canvas',
            attributes: const {
              'preserveAspectRatio': 'none',
              'aria-hidden': 'true',
            },
            [
              for (final tick in yScale.ticks)
                line(
                  classes: 'chart-grid',
                  x1: '0',
                  x2: '100',
                  y1: _num(top(tick)),
                  y2: _num(top(tick)),
                  const [],
                ),
              for (final tick in xScale.ticks)
                line(
                  classes: 'chart-grid',
                  x1: _num(left(tick)),
                  x2: _num(left(tick)),
                  y1: '0',
                  y2: '100',
                  const [],
                ),
              if (trendPoints.isNotEmpty)
                polyline(
                  classes: 'chart-trend',
                  points: [
                    for (final point in trendPoints)
                      '${_num(point.left)},${_num(point.top)}',
                  ].join(' '),
                  const [],
                ),
            ],
          ),
          // Point toward the better and worse corners: higher performance
          // for less cost is more efficient.
          const span(
            classes: 'chart-corner-label more-efficient',
            attributes: {'aria-hidden': 'true'},
            [.text('↖ More efficient')],
          ),
          const span(
            classes: 'chart-corner-label less-efficient',
            attributes: {'aria-hidden': 'true'},
            [.text('Less efficient ↘')],
          ),
          if (trendPoints.lastOrNull case final end?)
            span(
              classes: 'chart-trend-label',
              attributes: {
                'aria-hidden': 'true',
                'style': 'left: ${_pct(end.left)}; top: ${_pct(end.top)};',
              },
              const [.text('Trend')],
            ),
          for (final point in points)
            _point(point, position(point), offScale: isOffScale(point)),
          // Off-scale points show their value, since their position doesn't.
          for (final point in points)
            if (isOffScale(point))
              span(
                classes: 'chart-offscale-value',
                attributes: {'aria-hidden': 'true', 'style': position(point)},
                [.text(_cost.formatTick(point.x))],
              ),
          if (active != null) _tooltip(active, position(active)),
        ]),
        div(
          classes: 'chart-x-ticks',
          attributes: const {'aria-hidden': 'true'},
          [
            for (final tick in xScale.ticks)
              span(
                classes: 'chart-tick',
                attributes: {'style': 'left: ${_pct(left(tick))};'},
                [.text(_cost.formatTick(tick))],
              ),
          ],
        ),
        div(classes: 'chart-x-label', [.text(_cost.label)]),
      ],
    );

    return .fragment([
      chart,
      if (offScaleCount > 0)
        p(classes: 'chart-note', [
          .text(
            '$offScaleCount '
            '${offScaleCount == 1 ? 'run is' : 'runs are'} above '
            '${_cost.formatTick(xScale.upper)}, so '
            "${offScaleCount == 1 ? "it's" : "they're"} shown off scale "
            'at the right edge, labeled with '
            "${offScaleCount == 1 ? 'its' : 'their'} value.",
          ),
        ]),
    ]);
  }

  Component _point(
    ChartPoint point,
    String position, {
    required bool offScale,
  }) {
    final entry = point.entry;
    final key = entry.displayKey;
    final logo = component.providerLogos[entry.modelProvider.toLowerCase()];

    return button(
      classes: [
        'chart-point',
        if (offScale) 'off-scale',
        if (key == _activeKey) 'active',
      ].join(' '),
      type: .button,
      attributes: {
        'style': position,
        'aria-haspopup': 'dialog',
        'aria-label':
            '${entry.model} (${entry.reasoningEffort}), ${entry.agent}: '
            '${_performance.label} ${_performance.format(point.y)}, '
            '${_cost.label} ${_cost.format(point.x)}. Show details.',
      },
      events: {
        'click': (_) => component.onPointSelected(entry),
        'mouseenter': (_) => setState(() => _activeKey = key),
        'focus': (_) => setState(() => _activeKey = key),
        'mouseleave': (_) => _clearActive(key),
        'blur': (_) => _clearActive(key),
      },
      [
        if (logo != null)
          img(src: logo, alt: '', width: 16, height: 16)
        else
          span(classes: 'chart-point-initial', [
            .text(entry.modelProvider.isEmpty ? '?' : entry.modelProvider[0]),
          ]),
      ],
    );
  }

  /// Hides the tooltip if it's still showing [key].
  void _clearActive(String key) {
    if (_activeKey == key) setState(() => _activeKey = null);
  }

  Component _tooltip(ChartPoint point, String position) {
    final entry = point.entry;
    return div(
      classes: 'chart-tooltip',
      // The point's `aria-label` already has these details.
      attributes: {'aria-hidden': 'true', 'style': position},
      [
        strong([.text('${entry.model} · ${entry.reasoningEffort}')]),
        span(classes: 'chart-tooltip-agent', [.text(entry.agent)]),
        dl([
          dt([.text(_performance.label)]),
          dd([.text(_performance.format(point.y))]),
          dt([.text(_cost.label)]),
          dd([.text(_cost.format(point.x))]),
        ]),
      ],
    );
  }

  /// A labeled dropdown that selects one of [options].
  static Component _picker<T extends Enum>({
    required String id,
    required String labelText,
    required List<T> options,
    required T selected,
    required String Function(T) labelOf,
    required ValueChanged<T> onChanged,
  }) {
    return div(classes: 'bench-filter-group', [
      label(
        classes: 'filter-label',
        attributes: {'for': id},
        [.text(labelText)],
      ),
      select(
        id: id,
        onChange: (values) {
          final name = values.firstOrNull;
          for (final choice in options) {
            if (choice.name == name) onChanged(choice);
          }
        },
        [
          for (final choice in options)
            option(value: choice.name, selected: choice == selected, [
              .text(labelOf(choice)),
            ]),
        ],
      ),
    ]);
  }
}

/// How far beyond the plot's right edge off-scale points sit.
/// Matches `$off-scale-offset` in `_flutterbench-chart.scss`.
const _offScaleOffset = '32px';

/// [value] as an SVG coordinate with at most two decimals.
String _num(double value) => value.toStringAsFixed(2);

/// [value] as a CSS percentage with at most two decimals.
String _pct(double value) => '${value.toStringAsFixed(2)}%';
