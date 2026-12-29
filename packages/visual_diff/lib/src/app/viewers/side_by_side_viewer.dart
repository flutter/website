// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../models/diff_entry.dart';

/// A side-by-side comparison of the baseline and current screenshots.
class SideBySideViewer extends StatelessComponent {
  final DiffEntry entry;

  const SideBySideViewer({required this.entry, super.key});

  @override
  Component build(BuildContext context) {
    return div(classes: 'vd-2up-wrapper', [
      div(classes: 'vd-2up-pane', [
        div(classes: 'vd-pane-header', [
          const span([.text('Baseline')]),
          if (entry.baselineRelativePath == null)
            const span([.text('Unavailable')])
          else
            span([.text('${entry.width} × ${entry.height} px')]),
        ]),
        if (entry.baselineRelativePath != null)
          img(
            classes: 'vd-pane-img',
            src: '/${entry.baselineRelativePath}',
            alt: 'Baseline screenshot of ${entry.route}',
          )
        else
          const div(
            attributes: {
              'style':
                  'padding: 80px 40px; text-align: center; '
                  'color: var(--vd-text-muted); font-size: 13px;',
            },
            [.text('No baseline screenshot for this route and viewport.')],
          ),
      ]),
      div(classes: 'vd-2up-pane', [
        div(classes: 'vd-pane-header', [
          const span([.text('Current')]),
          if (entry.status == DiffStatus.failed)
            const span([.text('Failed')])
          else if (entry.currentRelativePath == null)
            const span([.text('Removed')])
          else
            span([.text('${entry.width} × ${entry.height} px')]),
        ]),
        if (entry.currentRelativePath != null)
          img(
            classes: 'vd-pane-img',
            src: '/${entry.currentRelativePath}',
            alt: 'Current screenshot of ${entry.route}',
          )
        else
          div(
            attributes: const {
              'style':
                  'padding: 80px 40px; text-align: center; '
                  'color: var(--vd-text-muted); font-size: 13px;',
            },
            [
              if (entry.status == DiffStatus.failed) ...[
                const div(
                  attributes: {
                    'style':
                        'color: #f97316; font-weight: 600; margin-bottom: 8px;',
                  },
                  [.text('Could not capture the current screenshot.')],
                ),
                if (entry.errorMessage != null)
                  div(
                    attributes: const {
                      'style':
                          'font-family: var(--vd-mono); font-size: 11px; '
                          'word-break: break-word;',
                    },
                    [.text(entry.errorMessage!)],
                  ),
              ] else
                const .text(
                  'No current screenshot for this route and viewport.',
                ),
            ],
          ),
      ]),
    ]);
  }
}
