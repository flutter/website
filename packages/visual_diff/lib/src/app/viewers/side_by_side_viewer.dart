// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../models/diff_entry.dart';
import 'viewer_message.dart';

/// A side-by-side comparison of the baseline and current screenshots.
class SideBySideViewer extends StatelessComponent {
  /// The comparison to show.
  final DiffEntry entry;

  /// Creates a side-by-side viewer for [entry].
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
          const ViewerMessage(
            [.text('No baseline screenshot for this route and viewport.')],
          ),
      ]),
      div(classes: 'vd-2up-pane', [
        div(classes: 'vd-pane-header', [
          const span([.text('Current')]),
          if (entry.status == .failed)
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
          ViewerMessage(
            [
              if (entry.status == .failed) ...[
                const div(
                  attributes: {
                    'style':
                        'color: #f97316; font-weight: 600; margin-bottom: 8px;',
                  },
                  [.text('Could not capture the current screenshot.')],
                ),
                if (entry.errorMessage case final errorMessage?)
                  div(
                    attributes: const {
                      'style':
                          'font-family: var(--vd-font-mono); font-size: 11px; '
                          'word-break: break-word;',
                    },
                    [.text(errorMessage)],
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
