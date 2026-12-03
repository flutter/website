// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../src/material_symbols_data.dart';
import '../../util.dart';

export '../../src/material_symbols_data.dart' show getMaterialSymbolPath;

/// A Material Symbols icon rendered as an SVG within a span element.
///
/// Uses [label] as the accessible name, falling back to [title].
/// If both are missing or blank, the icon is decorative.
class MaterialIcon extends StatelessComponent {
  const MaterialIcon(
    this.id, {
    this.title,
    this.label,
    this.size,
    this.filled = false,
    this.classes = const [],
    super.key,
  });

  /// Creates a [MaterialIcon] from a set of attributes parsed from Markdown.
  factory MaterialIcon.fromAttributes(
    Map<String, String> attributes,
  ) {
    final id =
        attributes['id'] ??
        (throw ArgumentError(
          'The "id" attribute is required for the Icon component.',
        ));
    final title = attributes['title'];
    final label = attributes['label'];
    final size = attributes['size'];
    final filled = attributes['filled'] == 'true';
    final classes = attributes['class']?.split(' ') ?? const [];

    return MaterialIcon(
      id,
      title: title,
      label: label,
      size: size,
      filled: filled,
      classes: classes,
    );
  }

  final String id;
  final String? title;
  final String? label;

  /// Optional custom size for the icon in a CSS unit, such as '1.25rem'.
  final String? size;
  final bool filled;
  final List<String> classes;

  @override
  Component build(BuildContext _) {
    final pathData = getMaterialSymbolPath(id, filled: filled);
    if (pathData == null) {
      throw ArgumentError.value(
        id,
        'id',
        'Material Symbol "$id"${filled ? ' (filled)' : ''} not found in '
            'material_symbols_data.dart. Ensure the icon name is a valid '
            'Material Symbol.',
      );
    }

    final explicitLabel = label?.trim() ?? '';
    final accessibleName = explicitLabel.isNotEmpty
        ? explicitLabel
        : title?.trim() ?? '';

    return span(
      classes: [
        'icon',
        ...classes,
      ].toClasses,
      attributes: {
        'title': ?title,
        if (accessibleName.isNotEmpty) ...{
          'role': 'img',
          'aria-label': accessibleName,
        } else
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
            path(const [], d: pathData),
          ],
        ),
      ],
    );
  }
}
