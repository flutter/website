// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../../components/common/icon.dart';
import '../icon/material_symbols_data.dart';

/// A Markdown custom component that renders `<Icon>` tags using [Icon].
///
/// Kept separate from [Icon] so client bundles do not reference
/// [MaterialSymbols.byName], preserving tree-shaking of unused icons.
final class IconMarkdownComponent extends CustomComponentBase {
  const IconMarkdownComponent();

  @override
  Pattern get pattern => RegExp(r'^Icon$', caseSensitive: false);

  @override
  Component apply(
    String name,
    Map<String, String> attributes,
    Component? child,
  ) {
    final id =
        attributes['id'] ??
        (throw ArgumentError(
          'The "id" attribute is required for the Icon component.',
        ));
    final data =
        MaterialSymbols.byName(id) ??
        (throw ArgumentError.value(
          id,
          'id',
          'Material Symbol "$id" not found in MaterialSymbols. '
          'Choose a name from the generated MaterialSymbols catalog.',
        ));
    final title = attributes['title'];
    final label = attributes['label'];
    final size = attributes['size'];
    final filled = attributes['filled'] == 'true';
    final classes = attributes['class']?.split(' ') ?? const [];

    return Icon(
      data,
      title: title,
      label: label,
      size: size,
      filled: filled,
      classes: classes,
    );
  }
}
