// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'header.dart';

/// Keyboard shortcuts for navigating and comparing routes.
class ShortcutsDialog extends StatelessComponent {
  /// Called when the user closes the dialog.
  final VoidCallback onClose;

  /// Creates a dialog that lists the keyboard shortcuts.
  const ShortcutsDialog({required this.onClose, super.key});

  @override
  Component build(BuildContext context) {
    final shortcuts = [
      ('Previous route', '↑ or K'),
      ('Next route', '↓ or J'),
      ('Search routes', '/'),
      ('Switch viewport', 'V'),
      for (final mode in ReviewMode.values) (mode.label, mode.keyHint),
      ('Switch screenshots in Toggle mode', 'Space'),
      ('Switch theme', 'T'),
      ('Close this dialog', 'Esc or ?'),
    ];

    return div(
      classes: 'vd-modal-backdrop',
      events: {'click': (_) => onClose()},
      [
        div(
          classes: 'vd-modal',
          events: {'click': (e) => e.stopPropagation()},
          [
            div(classes: 'vd-modal-header', [
              const span([.text('Keyboard shortcuts')]),
              button(
                classes: 'vd-icon-btn',
                attributes: const {
                  'aria-label': 'Close keyboard shortcuts',
                  'style': 'border: none;',
                },
                events: {'click': (_) => onClose()},
                const [.text('✕')],
              ),
            ]),
            div(classes: 'vd-modal-body', [
              for (final (label, kbd) in shortcuts)
                div(classes: 'vd-shortcut-row', [
                  span([.text(label)]),
                  span(classes: 'vd-kbd', [.text(kbd)]),
                ]),
            ]),
          ],
        ),
      ],
    );
  }
}
