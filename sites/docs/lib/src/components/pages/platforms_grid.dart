// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/common/button.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/components/common/tags.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/material_symbols.dart';

class PlatformsGrid extends CustomComponentBase {
  const PlatformsGrid();

  @override
  Pattern get pattern => 'PlatformsGrid';

  @override
  Component apply(
    String name,
    Map<String, String> attributes,
    Component? child,
  ) {
    return div(classes: 'platforms-grid', [
      ?child,
    ]);
  }
}

class PlatformCard extends CustomComponentBase {
  const PlatformCard();

  @override
  Pattern get pattern => 'PlatformCard';

  @override
  Component apply(
    String name,
    Map<String, String> attributes,
    Component? child,
  ) {
    final (
      name,
      icon,
      arch,
      supported,
      ciTested,
      unsupported,
      deployToLink,
    ) = switch (attributes) {
      {
        'name': final String name,
        'icon': final String icon,
        'arch': final String arch,
        'supported': final String supported,
        'ci-tested': final String ciTested,
        'unsupported': final String unsupported,
        'deploy-to-link': final String deployToLink,
      } =>
        (
          name,
          icon,
          arch
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList(),
          supported,
          ciTested,
          unsupported,
          deployToLink,
        ),
      _ => throw ArgumentError(
        'PlatformCard must have a name, icon, arch, supported, '
        'ci-tested, unsupported, and deploy-to-link attribute.',
      ),
    };

    final deployTo = attributes['deploy-to'] ?? name;

    final iconData =
        MaterialSymbols.byName(icon) ??
        (throw ArgumentError.value(
          icon,
          'icon',
          'Material Symbol "$icon" not found in MaterialSymbols.',
        ));

    return div(classes: 'platform-card', [
      div(classes: 'platform-card-header', [
        Icon(iconData),
        h3([.text(name)]),
        Button(
          content: 'Deploy to $deployTo',
          href: deployToLink,
        ),
      ]),
      Tags(
        [
          for (final architecture in arch)
            Tag(
              architecture,
              color: .subtleGrey,
              size: .small,
            ),
        ],
        classes: const ['platform-card-tags'],
      ),

      div(classes: 'platform-card-details', [
        span([
          const span(classes: 'platform-card-supported', [.text('Supported')]),
          span([DashMarkdown(inline: true, content: supported)]),
        ]),
        span([
          const span(classes: 'platform-card-ci-tested', [.text('CI tested')]),
          span([.text(ciTested)]),
        ]),
        span([
          const span(classes: 'platform-card-unsupported', [
            .text('Unsupported'),
          ]),
          span([.text(unsupported)]),
        ]),
      ]),
    ]);
  }
}
