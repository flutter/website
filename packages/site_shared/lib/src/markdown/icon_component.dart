// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../../components/common/icon.dart';
import '../../material_symbols.dart';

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

    return Icon(
      MaterialSymbols.byName(id, filled: attributes['filled'] == 'true'),
      title: attributes['title'],
      label: attributes['label'],
      size: attributes['size'],
      classes: attributes['class']?.split(' ') ?? const [],
    );
  }
}
