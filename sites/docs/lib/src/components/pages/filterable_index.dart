// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Reusable shell components for filterable index pages.
///
/// The pages provide their own filter controls and results list,
/// but the surrounding layout, search field, and sidebar are the same,
/// and are styled by `_filterable-index.scss`.
library;

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:site_shared/components/common/button.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/components/common/search.dart';
import 'package:site_shared/components/utils/global_event_listener.dart';
import 'package:site_shared/material_symbols.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

/// The right-hand column of a filterable index page.
///
/// Renders [children] within a card titled 'Filter by', with [footer] pinned
/// below it. On narrow screens the card and footer become a drawer that slides
/// in from the right, toggled by the [FilterSearchGroup] search field.
class FiltersSidebar extends StatelessComponent {
  const FiltersSidebar({
    required this.drawerToggleId,
    required this.children,
    this.footer = const [],
    super.key,
  });

  /// The ID of the checkbox that toggles the drawer on narrow screens.
  final String drawerToggleId;

  /// The filter controls, rendered within the filter card.
  final List<Component> children;

  /// Optional page-specific content, rendered below the filter card.
  final List<Component> footer;

  @override
  Component build(BuildContext context) {
    return div(classes: 'right-col', [
      input(
        type: InputType.checkbox,
        id: drawerToggleId,
        classes: 'filter-drawer-toggle',
        attributes: const {'hidden': 'true'},
      ),
      div(classes: 'filter-sidebar', [
        div(classes: 'filter-group-wrapper', [
          div(classes: 'filter-group', [
            div(classes: 'filter-header', [
              const div(classes: 'table-title', [.text('Filter by')]),
              label(
                attributes: {
                  'for': drawerToggleId,
                  'aria-hidden': 'true',
                },
                classes: 'close-icon',
                const [Icon(MaterialSymbols.close)],
              ),
            ]),
            ...children,
          ]),
        ]),
        ...footer,
      ]),
    ]);
  }
}

/// The search field of a filterable index page,
/// followed by the page-specific [children], such as a result count.
///
/// On narrow screens, the field also contains the button
/// that opens the [FiltersSidebar] drawer.
class FilterSearchGroup extends StatelessComponent {
  const FilterSearchGroup({
    required this.drawerToggleId,
    required this.searchId,
    required this.placeholder,
    required this.label,
    required this.value,
    required this.onInput,
    this.children = const [],
    super.key,
  });

  /// The ID of the checkbox that toggles the [FiltersSidebar] drawer.
  final String drawerToggleId;

  /// The ID of the search field, so the page can label it.
  final String searchId;

  /// The placeholder text displayed in the search field.
  final String placeholder;

  /// The accessibility label for the search field.
  final String label;

  /// The current value of the search field.
  final String value;

  /// Callback triggered when the search field input changes.
  final void Function(String) onInput;

  /// Content rendered below the search field.
  final List<Component> children;

  @override
  Component build(BuildContext context) {
    return div(classes: 'filter-search-group', [
      SearchBar(
        placeholder: placeholder,
        label: label,
        value: value,
        id: searchId,
        onInput: onInput,
        trailing: _DrawerToggleButton(drawerToggleId),
      ),
      ...children,
    ]);
  }
}

/// The button that opens the filter drawer on narrow screens.
///
/// Also closes the drawer again when anything outside of it is clicked.
class _DrawerToggleButton extends StatelessComponent {
  const _DrawerToggleButton(this._drawerToggleId);

  /// The ID of the checkbox that this button toggles.
  final String _drawerToggleId;

  /// The checkbox that controls the drawer, if present.
  web.HTMLInputElement? get _toggle =>
      web.document.getElementById(_drawerToggleId) as web.HTMLInputElement?;

  @override
  Component build(BuildContext context) {
    return GlobalEventListener(
      onClick: (event) {
        final toggle = _toggle;
        if (toggle == null || !toggle.checked) return;

        final target = event.target;
        if (target == null || !target.isA<web.Element>()) return;

        final element = target as web.Element;
        // Keep the drawer open for clicks anywhere within it,
        // including in the sidebar footer.
        if (element.closest('.filter-sidebar') == null &&
            element.closest('.show-filters-button') == null) {
          toggle.checked = false;
        }
      },
      Button(
        icon: MaterialSymbols.filter_list,
        classes: const ['show-filters-button'],
        attributes: const {'aria-label': 'Show filters'},
        onClick: () {
          if (_toggle case final toggle?) {
            toggle.checked = !toggle.checked;
          }
        },
      ),
    );
  }
}
