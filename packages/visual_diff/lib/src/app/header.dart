// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../models/diff_manifest.dart';

/// A way to compare the baseline with the current build.
enum ReviewMode {
  /// Shows the baseline and current screenshots next to each other.
  sideBySide('Side by side', '1'),

  /// Reveals each screenshot with a draggable divider.
  swipe('Swipe', '2'),

  /// Overlays the screenshots with adjustable opacity.
  onionSkin('Onion skin', '3'),

  /// Highlights the pixels that changed.
  diffMask('Diff mask', '4'),

  /// Switches between the screenshots in place.
  toggle('Toggle', '5'),

  /// Compares the page titles, canonical URLs, and `<meta>` tags.
  metadata('Metadata', '6');

  /// The name of this mode in the report.
  final String label;

  /// The key that selects this mode.
  final String keyHint;

  const ReviewMode(this.label, this.keyHint);
}

/// The report summary and controls for selecting a comparison mode.
class HeaderComponent extends StatelessComponent {
  /// The report to summarize.
  final DiffManifest manifest;

  /// The number of routes with visual changes.
  final int changedRoutesCount;

  /// The selected comparison mode.
  final ReviewMode currentMode;

  /// Called with the comparison mode that the user selects.
  final ValueChanged<ReviewMode> onModeChanged;

  /// Whether the report uses the dark theme.
  final bool isDarkMode;

  /// Called when the user switches between the light and dark themes.
  final VoidCallback onToggleTheme;

  /// Called when the user opens the keyboard shortcuts.
  final VoidCallback onOpenShortcuts;

  /// Creates a header that summarizes [manifest].
  const HeaderComponent({
    required this.manifest,
    required this.changedRoutesCount,
    required this.currentMode,
    required this.onModeChanged,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onOpenShortcuts,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return header(classes: 'vd-header', [
      div(classes: 'vd-brand', [
        const span(
          attributes: {'style': 'font-size: 18px;'},
          [.text('📸')],
        ),
        const span([.text('Visual diff')]),
        span(classes: 'vd-brand-badge', [.text(manifest.site.toUpperCase())]),
        if (changedRoutesCount > 0)
          span(
            classes: 'vd-badge vd-badge-changed',
            attributes: const {'title': 'Routes with visual changes'},
            [.text('Changed ($changedRoutesCount)')],
          )
        else if (!manifest.hasDiff)
          const span(
            classes: 'vd-badge vd-badge-unchanged',
            [.text('No changes')],
          ),
        if (manifest.metadataChangedCount > 0)
          span(
            classes: 'vd-badge',
            attributes: {
              'style':
                  'background: rgba(14, 165, 233, 0.15); color: #0284c7; '
                  'border: 1px solid rgba(14, 165, 233, 0.3); '
                  'font-weight: 600;',
              'title':
                  'Screenshots with metadata changes: '
                  '${manifest.metadataChangedCount}',
            },
            [.text('Metadata (${manifest.metadataChangedCount})')],
          ),
      ]),

      div(classes: 'vd-header-center', [
        div(classes: 'vd-mode-pills', [
          for (final mode in ReviewMode.values)
            button(
              classes: [
                'vd-mode-btn',
                if (currentMode == mode) 'active',
              ].join(' '),
              events: {'click': (_) => onModeChanged(mode)},
              [
                .text(mode.label),
                span(classes: 'vd-mode-key', [.text(mode.keyHint)]),
              ],
            ),
        ]),
      ]),

      div(classes: 'vd-header-actions', [
        button(
          classes: 'vd-icon-btn',
          attributes: {
            'title': isDarkMode ? 'Use light theme (T)' : 'Use dark theme (T)',
            'aria-label': isDarkMode ? 'Use light theme' : 'Use dark theme',
          },
          events: {'click': (_) => onToggleTheme()},
          [
            .text(isDarkMode ? '☀️' : '🌙'),
          ],
        ),

        button(
          classes: 'vd-icon-btn',
          attributes: const {
            'title': 'Keyboard shortcuts (?)',
            'aria-label': 'Keyboard shortcuts',
          },
          events: {'click': (_) => onOpenShortcuts()},
          const [
            .text('?'),
          ],
        ),
      ]),
    ]);
  }
}
