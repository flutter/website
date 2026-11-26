// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:site_shared/material_symbols.dart';

/// A Material Symbols icon as a `span` containing an SVG.
class Icon extends StatelessComponent {
  const Icon({
    required this.symbol,
    this.label,
    this.size = IconSize.md,
    this.filled = false,
    this.classes,
    super.key,
  });

  const Icon.linkArrow({bool large = false})
    : this(
        symbol: 'arrow_forward',
        size: large ? .sm : .xs,
        classes: const ['link-arrow-icon'],
      );

  /// The ID of the Material Symbol to use.
  final String symbol;

  /// The label to use for accessibility.
  ///
  /// If not specified, the icon is marked as hidden from screen readers.
  final String? label;

  /// The size of the icon.
  final IconSize size;

  /// Whether the icon is filled.
  final bool filled;

  /// Extra classes to apply to the icon's span.
  final List<String>? classes;

  @override
  Component build(BuildContext context) {
    final pathData = getMaterialSymbolPath(symbol, filled: filled);
    if (pathData == null) {
      throw ArgumentError.value(
        symbol,
        'symbol',
        'Material Symbol "$symbol"${filled ? ' (filled)' : ''} not found in '
        'material_symbols_data.dart. Ensure the icon name is a valid '
        'Material Symbol.',
      );
    }

    return span(
      classes: [
        'icon',
        'material-symbols',
        'icon-${size.name}',
        ...?classes,
      ].join(' '),
      attributes: {
        if (label case final label?)
          'aria-label': label
        else
          'aria-hidden': 'true',
      },
      [
        svg(
          viewBox: '0 -960 960 960',
          attributes: const {
            'width': '1em',
            'height': '1em',
            'fill': 'currentColor',
            'aria-hidden': 'true',
          },
          [
            path(const [], d: pathData),
          ],
        ),
      ],
    );
  }
}

enum IconSize {
  xs,
  sm,
  md,
  lg,
}
