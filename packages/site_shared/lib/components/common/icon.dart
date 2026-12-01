// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../src/icon/icon_data.dart';
import '../../util.dart';

export '../../src/icon/icon_data.dart';

/// A Material Symbols icon rendered as an SVG within a span element.
class Icon extends StatelessComponent {
  const Icon(
    this.data, {
    this.title,
    this.label,
    this.size,
    this.filled = false,
    this.classes = const [],
    super.key,
  });

  final IconData data;
  final String? title;
  final String? label;

  /// Optional custom size for the icon in a CSS unit, such as '1.25rem'.
  final String? size;
  final bool filled;
  final List<String> classes;

  @override
  Component build(BuildContext _) {
    return span(
      classes: [
        'icon',
        ...classes,
      ].toClasses,
      attributes: {
        'title': ?title,
        if (label ?? title case final labelToUse?)
          'aria-label': labelToUse
        else
          'aria-hidden': 'true',
        if (size case final sizeToUse?) 'style': '--icon-size: $sizeToUse;',
      },
      [
        svg(
          viewBox: '0 -960 960 960',
          attributes: const {
            'aria-hidden': 'true',
          },
          [
            path(const [], d: data.path(filled: filled)),
          ],
        ),
      ],
    );
  }
}
