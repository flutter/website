// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../models/diff_entry.dart';

/// A mask that highlights the pixels that changed.
class DiffMaskViewer extends StatelessComponent {
  final DiffEntry entry;

  const DiffMaskViewer({required this.entry, super.key});

  @override
  Component build(BuildContext context) {
    if (entry.diffRelativePath == null) {
      return div(
        attributes: const {
          'style':
              'padding: 80px 40px; text-align: center; '
              'color: var(--vd-text-muted); font-size: 13px;',
        },
        [
          .text(
            switch (entry.status) {
              DiffStatus.unchanged =>
                'No visual changes met the comparison threshold.',
              DiffStatus.failed =>
                'Capture failed. '
                    'Select "Side by side" to review the error.',
              DiffStatus.added || DiffStatus.removed =>
                'A diff mask requires both screenshots. '
                    'Select "Side by side" to review this route.',
              DiffStatus.changed => 'No diff mask is available for this page.',
            },
          ),
        ],
      );
    }

    return div(classes: 'vd-diff-wrapper', [
      img(
        classes: 'vd-diff-img',
        src: '/${entry.diffRelativePath}',
        alt: 'Changed pixels on ${entry.route}',
      ),
    ]);
  }
}
