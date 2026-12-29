// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:js_interop';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../../models/diff_entry.dart';
import '../keyboard.dart';

/// A view that switches between the baseline and current screenshots.
class ToggleViewer extends StatefulComponent {
  /// The comparison to show.
  final DiffEntry entry;

  /// Whether to show the current screenshot first instead of the baseline.
  final bool initialShowCurrent;

  /// Creates a toggle viewer for [entry].
  const ToggleViewer({
    required this.entry,
    this.initialShowCurrent = false,
    super.key,
  });

  @override
  State<ToggleViewer> createState() => _ToggleViewerState();
}

class _ToggleViewerState extends State<ToggleViewer> {
  late bool showCurrent;
  JSFunction? _spaceListener;

  @override
  void initState() {
    super.initState();
    showCurrent = component.initialShowCurrent;

    if (kIsWeb) {
      _spaceListener = ((web.KeyboardEvent e) {
        if (e.key == ' ' && !isReservedKeyEvent(e)) {
          e.preventDefault();
          toggle();
        }
      }).toJS;
      web.window.addEventListener('keydown', _spaceListener!);
    }
  }

  @override
  void dispose() {
    if (kIsWeb && _spaceListener != null) {
      web.window.removeEventListener('keydown', _spaceListener!);
    }
    super.dispose();
  }

  bool get canToggle =>
      component.entry.baselineRelativePath != null &&
      component.entry.currentRelativePath != null;

  void toggle() {
    if (!canToggle) return;
    setState(() {
      showCurrent = !showCurrent;
    });
  }

  @override
  Component build(BuildContext context) {
    final entry = component.entry;
    final baselineSrc = entry.baselineRelativePath != null
        ? '/${entry.baselineRelativePath}'
        : null;
    final currentSrc = entry.currentRelativePath != null
        ? '/${entry.currentRelativePath}'
        : null;

    final activeSrc = showCurrent
        ? (currentSrc ?? baselineSrc)
        : (baselineSrc ?? currentSrc);
    final isCurrent = canToggle ? showCurrent : currentSrc != null;
    final activeLabel = isCurrent ? 'Current' : 'Baseline';

    return div(
      classes: 'vd-toggle-wrapper',
      events: {'click': (_) => toggle()},
      attributes: {if (canToggle) 'style': 'cursor: pointer;'},
      [
        if (activeSrc != null)
          img(
            classes: 'vd-toggle-img',
            src: activeSrc,
            alt: '$activeLabel screenshot of ${entry.route}',
          ),
        div(
          classes: 'vd-toggle-indicator',
          attributes: {
            'style': isCurrent
                ? 'border-color: #3fb950; color: #3fb950;'
                : 'border-color: #2f81f7; color: #58a6ff;',
          },
          [
            if (canToggle)
              .text('$activeLabel · Click or press Space to switch')
            else if (activeSrc != null)
              .text('$activeLabel screenshot only')
            else
              const .text('No screenshots available.'),
          ],
        ),
      ],
    );
  }
}
