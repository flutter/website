// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../models/diff_entry.dart';
import '../models/diff_route.dart';
import 'header.dart';
import 'viewers/diff_mask_viewer.dart';
import 'viewers/metadata_viewer.dart';
import 'viewers/onion_skin_viewer.dart';
import 'viewers/side_by_side_viewer.dart';
import 'viewers/swipe_slider_viewer.dart';
import 'viewers/toggle_viewer.dart';

/// The comparison and viewport controls for the selected route.
class CanvasComponent extends StatelessComponent {
  /// The selected route, or `null` if none is selected.
  final DiffRoute? route;

  /// The comparison to show for [route], if available.
  final DiffEntry? entry;

  /// The name of the selected viewport.
  final String activeViewport;

  /// Called with the name of the viewport that the user selects.
  final ValueChanged<String> onViewportChanged;

  /// The way to compare the screenshots or metadata.
  final ReviewMode mode;

  /// Creates a canvas that shows [entry] in the specified [mode].
  const CanvasComponent({
    required this.route,
    required this.entry,
    required this.activeViewport,
    required this.onViewportChanged,
    required this.mode,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final activeRoute = route;
    final activeEntry = entry;

    if (activeRoute == null || activeEntry == null) {
      return const main_(classes: 'vd-canvas', [
        div(
          classes: 'vd-viewport-container',
          attributes: {
            'style':
                'display: flex; align-items: center; justify-content: center;',
          },
          [
            div(
              attributes: {
                'style':
                    'text-align: center; color: var(--vd-text-muted); '
                    'font-size: 14px;',
              },
              [
                span(
                  attributes: {
                    'style':
                        'font-size: 32px; display: block; margin-bottom: 8px;',
                  },
                  [.text('🔍')],
                ),
                .text(
                  'Select a route to review its screenshots and metadata.',
                ),
              ],
            ),
          ],
        ),
      ]);
    }

    return main_(classes: 'vd-canvas', [
      div(classes: 'vd-canvas-bar', [
        div(classes: 'vd-canvas-info', [
          span(classes: 'vd-canvas-route', [.text(activeRoute.route)]),
          span(
            classes: 'vd-badge vd-badge-${activeRoute.status.name}',
            [.text(activeRoute.status.label)],
          ),
          if (activeRoute.hasHeaderDiff)
            const span(
              classes: 'vd-badge',
              attributes: {
                'style':
                    'background: rgba(14, 165, 233, 0.15); color: #0284c7; '
                    'border: 1px solid rgba(14, 165, 233, 0.3);',
                'title': 'The page title, canonical URL, or meta tags changed.',
              },
              [.text('Metadata')],
            ),
          span(
            classes: 'vd-canvas-dimensions',
            [.text('${activeEntry.width} × ${activeEntry.height} px')],
          ),
        ]),

        div(classes: 'vd-viewport-switcher', [
          for (final vp in ['desktop', 'mobile'])
            () {
              final vpEntry = activeRoute.viewports[vp];
              final hasVp = vpEntry != null;
              final isVpActive = activeViewport == vp;
              final label = vp == 'desktop' ? 'Desktop' : 'Mobile';
              return button(
                classes: [
                  'vd-vp-btn',
                  if (isVpActive) 'active',
                  if (!hasVp) 'disabled',
                ].join(' '),
                attributes: {
                  if (!hasVp) 'disabled': 'true',
                  'title': hasVp
                      ? 'Switch to the $vp viewport (V)'
                      : 'No $vp screenshot for this route',
                },
                events: hasVp ? {'click': (_) => onViewportChanged(vp)} : null,
                [
                  span(
                    classes: 'vd-vp-icon',
                    [.text(vp == 'desktop' ? '🖥️' : '📱')],
                  ),
                  span(classes: 'vd-vp-label', [.text(label)]),
                  if (hasVp)
                    span(
                      classes: 'vd-status-dot ${vpEntry.status.name}',
                      attributes: const {
                        'style': 'margin-left: 2px; width: 7px; height: 7px;',
                      },
                      const [],
                    ),
                  if (hasVp && vpEntry.hasDiff)
                    span(
                      classes: 'vd-vp-diff-pill',
                      [.text('${vpEntry.diffPercentage.toStringAsFixed(1)}%')],
                    ),
                ],
              );
            }(),
        ]),

        div(classes: 'vd-canvas-metrics', [
          if (activeEntry.status == .changed) ...[
            span(
              attributes: const {
                'style':
                    'color: var(--vd-badge-changed-text); font-weight: 600;',
              },
              [
                .text(
                  '${activeEntry.diffPercentage.toStringAsFixed(2)}% changed '
                  '(${activeEntry.diffPixels} px)',
                ),
              ],
            ),
          ] else if (activeEntry.status == .unchanged) ...[
            const span(
              attributes: {
                'style':
                    'color: var(--vd-badge-unchanged-text); font-weight: 500;',
              },
              [.text('No visual changes')],
            ),
          ],
        ]),
      ]),

      div(classes: 'vd-viewport-container', [
        switch (mode) {
          .sideBySide => SideBySideViewer(entry: activeEntry),
          .swipe => SwipeSliderViewer(entry: activeEntry),
          .onionSkin => OnionSkinViewer(entry: activeEntry),
          .diffMask => DiffMaskViewer(entry: activeEntry),
          .toggle => ToggleViewer(entry: activeEntry),
          .metadata => MetadataViewer(entry: activeEntry),
        },
      ]),
    ]);
  }
}
