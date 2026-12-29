// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// A message to show when a screenshot or comparison is unavailable.
class ViewerMessage extends StatelessComponent {
  final List<Component> children;

  const ViewerMessage(this.children, {super.key});

  @override
  Component build(BuildContext context) => div(
    attributes: const {
      'style':
          'padding: 80px 40px; text-align: center; '
          'color: var(--vd-text-muted); font-size: 13px;',
    },
    children,
  );
}
