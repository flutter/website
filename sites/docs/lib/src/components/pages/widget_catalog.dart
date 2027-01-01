// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:collection/collection.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/material_symbols.dart';
import 'package:site_shared/util.dart';

import '../../models/widget_catalog_model.dart';

class WidgetCatalogCategories extends CustomComponentBase {
  const WidgetCatalogCategories();

  @override
  Pattern get pattern => 'WidgetCatalogCategories';

  @override
  Component apply(
    String name,
    Map<String, String> attributes,
    Component? child,
  ) {
    return Builder(
      builder: (context) {
        final categories = switch (context.page.data) {
          {'catalog': {'index': final List<Object?> index}} =>
            index
                .cast<Map<String, Object?>>()
                .map(WidgetCatalogCategory.new)
                .sortedBy((c) => c.name),
          _ => throw Exception(
            'Widget Catalog not found. '
            'Make sure the `data/catalog/index.yml` file exists.',
          ),
        };

        const excludedCategories = {
          'Cupertino',
          'Material components',
          'Material 2 components',
        };

        return div(classes: 'card-grid', [
          for (final category in categories)
            if (!excludedCategories.contains(category.name))
              a(
                href: '${context.page.url}/${category.id}',
                classes: 'card outlined-card',
                [
                  div(classes: 'card-header', [
                    span(classes: 'card-title', [.text(category.name)]),
                  ]),
                  div(classes: 'card-content', [
                    p([.text(category.description)]),
                  ]),
                ],
              ),
        ]);
      },
    );
  }
}

class WidgetCatalogGrid extends CustomComponentBase {
  const WidgetCatalogGrid();

  @override
  Pattern get pattern => 'WidgetCatalogGrid';

  @override
  Component apply(
    String name,
    Map<String, String> attributes,
    Component? child,
  ) {
    return Builder(
      builder: (context) {
        final widgets = switch (context.page.data) {
          {'catalog': {'widgets': final List<Object?> widgets}} =>
            widgets
                .cast<Map<String, Object?>>()
                .map(WidgetCatalogWidget.new)
                .sortedBy((c) => c.name),
          _ => throw Exception(
            'Catalog not found. '
            'Make sure the `data/catalog/widgets.yml` file exists.',
          ),
        };

        return div(classes: 'card-grid', [
          for (final widget in widgets) WidgetCatalogCard(widget: widget),
        ]);
      },
    );
  }
}

class WidgetCatalogCard extends StatelessComponent {
  const WidgetCatalogCard({
    required this.widget,
    this.isMaterialCatalog = false,
    this.subcategory,
    super.key,
  });

  final WidgetCatalogWidget widget;
  final bool isMaterialCatalog;
  final WidgetCatalogSubcategory? subcategory;

  @override
  Component build(BuildContext context) {
    return a(href: widget.link, classes: 'card outlined-card', [
      _buildCardImageHolder(),
      div(classes: 'card-header', [
        span(classes: 'card-title', _splitCamelCase(widget.name)),
      ]),
      div(classes: 'card-content', [
        p([
          DashMarkdown(
            inline: true,
            content: truncateWords(widget.description, 25),
          ),
        ]),
      ]),
    ]);
  }

  Component _buildCardImageHolder() {
    final holderClass = isMaterialCatalog
        ? 'card-image-holder-material-3'
        : 'card-image-holder';

    final imageAlt = isMaterialCatalog
        ? 'Rendered example of the ${widget.name} Material widget.'
        : 'Rendered image or visualization of the ${widget.name} widget.';

    final styleAttributes = isMaterialCatalog && subcategory?.color != null
        ? {'style': '--bg-color: ${subcategory?.color}'}
        : <String, String>{};

    const placeholder = div(
      classes: 'widget-catalog-placeholder',
      attributes: {'aria-hidden': 'true'},
      [
        Icon(MaterialSymbols.widgets, size: '2rem'),
        span([.text('No preview available')]),
      ],
    );

    return div(
      classes: holderClass,
      attributes: styleAttributes,
      [
        if (isMaterialCatalog) ...[
          // Material catalog always expects an image.
          if (widget.imageSrc case final imageSrc? when imageSrc.isNotEmpty)
            img(alt: imageAlt, src: imageSrc)
          else
            placeholder,
          if (widget.hoverBackgroundSrc case final hoverBackgroundSrc?
              when hoverBackgroundSrc.isNotEmpty)
            div(classes: 'card-image-material-3-hover', [
              img(
                alt:
                    'Decorated background for '
                    'Material widget visualizations.',
                src: hoverBackgroundSrc,
                attributes: {'aria-hidden': 'true'},
              ),
            ]),
        ] else ...[
          // Standard catalog prefers vector, then image, then placeholder.
          if (widget.vector case final vector? when vector.isNotEmpty)
            RawText(vector)
          else if (widget.imageSrc case final imageSrc?
              when imageSrc.isNotEmpty)
            img(alt: imageAlt, src: imageSrc)
          else
            placeholder,
        ],
      ],
    );
  }
}

class WidgetCardGrid extends StatelessComponent {
  const WidgetCardGrid({
    required this.widgets,
    required this.isMaterialCatalog,
    this.subcategory,
  });

  final List<WidgetCatalogWidget> widgets;
  final bool isMaterialCatalog;
  final WidgetCatalogSubcategory? subcategory;

  @override
  Component build(BuildContext _) => div(
    classes: [
      'card-grid',
      if (isMaterialCatalog) 'material-cards',
    ].toClasses,
    [
      for (final widget in widgets)
        WidgetCatalogCard(
          widget: widget,
          isMaterialCatalog: isMaterialCatalog,
          subcategory: subcategory,
        ),
    ],
  );
}

final RegExp _camelCaseSplitRegex = RegExp(
  r'(?<=[a-z])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])',
);

/// Splits an UpperCamelCase [name] into its constituent parts,
/// interleaving `<wbr>` elements to allow the browser to
/// break long widget names across lines.
List<Component> _splitCamelCase(String name) {
  final parts = name.split(_camelCaseSplitRegex);
  if (parts.length <= 1) return [.text(name)];
  return [
    .text(parts.first),
    for (var partIndex = 1; partIndex < parts.length; partIndex += 1) ...[
      const wbr(),
      .text(parts[partIndex]),
    ],
  ];
}
