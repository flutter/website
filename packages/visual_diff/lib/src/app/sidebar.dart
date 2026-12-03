// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../models/diff_entry.dart';
import '../models/diff_manifest.dart';
import '../models/diff_route.dart';

/// The sidebar containing the search bar, status filters, and flat route list.
class SidebarComponent extends StatelessComponent {
  final DiffManifest manifest;
  final List<DiffRoute> filteredRoutes;
  final DiffRoute? selectedRoute;
  final ValueChanged<DiffRoute> onSelectRoute;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final String statusFilter;
  final ValueChanged<String> onStatusFilterChanged;
  final bool sortByChange;
  final VoidCallback onToggleSortByChange;
  final Map<String, DiffRoute> allRoutes;

  const SidebarComponent({
    required this.manifest,
    required this.filteredRoutes,
    required this.selectedRoute,
    required this.onSelectRoute,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.statusFilter,
    required this.onStatusFilterChanged,
    required this.sortByChange,
    required this.onToggleSortByChange,
    required this.allRoutes,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final allRoutesList = allRoutes.values.toList();
    final totalUniqueRoutes = allRoutesList.length;
    final changedRoutes = allRoutesList
        .where((r) => r.status == DiffStatus.changed)
        .length;
    final addedRoutes = allRoutesList
        .where((r) => r.status == DiffStatus.added)
        .length;
    final removedRoutes = allRoutesList
        .where((r) => r.status == DiffStatus.removed)
        .length;
    final failedRoutes = allRoutesList
        .where((r) => r.status == DiffStatus.failed)
        .length;
    final unchangedRoutes = allRoutesList
        .where((r) => r.status == DiffStatus.unchanged)
        .length;

    return aside(classes: 'vd-sidebar', [
      // Search and Filter controls
      div(classes: 'vd-sidebar-search', [
        div(classes: 'vd-search-wrapper', [
          const span(classes: 'vd-search-icon', [.text('🔍')]),
          input(
            id: 'vd-search-input',
            classes: 'vd-search-input',
            type: InputType.text,
            attributes: {
              'placeholder': 'Search routes (Press /)...',
              'value': searchQuery,
            },
            events: {
              'input': (e) {
                if (e.target case final web.HTMLInputElement inputEl) {
                  onSearchChanged(inputEl.value);
                }
              },
            },
          ),
          if (searchQuery.isNotEmpty)
            button(
              classes: 'vd-icon-btn',
              attributes: const {
                'style':
                    'position: absolute; right: 34px; '
                    'width: 20px; height: 20px; border: none; font-size: 11px;',
              },
              events: {'click': (_) => onSearchChanged('')},
              const [.text('✕')],
            ),
          // Sort toggle
          div(
            attributes: const {
              'style': 'display: flex; gap: 2px; margin-left: 6px;',
            },
            [
              button(
                classes: [
                  'vd-icon-btn',
                  if (sortByChange) 'active',
                ].join(' '),
                attributes: {
                  'title': sortByChange
                      ? 'Sorting by diff % (highest first) — '
                            'click to sort alphabetically'
                      : 'Sorting alphabetically by route — '
                            'click to sort by diff %',
                  'style': 'font-size: 13px; width: 24px; height: 24px;',
                },
                events: {'click': (_) => onToggleSortByChange()},
                const [.text('⇅')],
              ),
            ],
          ),
        ]),

        // Status filter tabs for deduplicated routes
        div(classes: 'vd-status-filters', [
          for (final filter in [
            ('all', 'All', totalUniqueRoutes),
            ('changed', 'Changed', changedRoutes),
            ('failed', 'Failed', failedRoutes),
            ('added', 'Added', addedRoutes),
            ('removed', 'Removed', removedRoutes),
            ('unchanged', 'Unchanged', unchangedRoutes),
          ])
            if (filter.$3 > 0 || filter.$1 == 'all')
              button(
                classes: [
                  'vd-filter-pill',
                  if (statusFilter == filter.$1) 'active',
                ].join(' '),
                events: {
                  'click': (_) => onStatusFilterChanged(filter.$1),
                },
                [
                  .text(filter.$2),
                  span(classes: 'vd-count', [.text('(${filter.$3})')]),
                ],
              ),
        ]),
      ]),

      // Scrollable flat route list
      div(classes: 'vd-route-list', [
        if (filteredRoutes.isEmpty)
          const div(
            attributes: {
              'style':
                  'padding: 32px 16px; text-align: center; '
                  'color: var(--vd-text-muted); font-size: 13px;',
            },
            [.text('No matching routes found.')],
          )
        else
          div(classes: 'vd-tree-container', [
            for (final route in filteredRoutes)
              _buildRouteRow(route),
          ]),
      ]),
    ]);
  }

  Component _buildRouteRow(DiffRoute route) {
    final isSelected =
        selectedRoute != null && selectedRoute!.route == route.route;
    final routeStatus = route.status;

    return div(
      classes: [
        'vd-tree-node',
        if (isSelected) 'selected',
      ].join(' '),
      attributes: const {
        'style': 'padding-left: 8px;',
      },
      events: {
        'click': (_) => onSelectRoute(route),
      },
      [
        // Status circle dot icon
        span(
          classes: 'vd-status-dot ${routeStatus.name}',
          attributes: {
            'title': 'Status: ${routeStatus.name}',
          },
          [
            .text(
              routeStatus == DiffStatus.failed
                  ? '⚠'
                  : (routeStatus == DiffStatus.unchanged ? '○' : '●'),
            ),
          ],
        ),

        // Full route path label
        span(
          classes: 'vd-tree-label',
          attributes: {'title': route.route},
          [
            .text(route.route == '/' ? '/ (home)' : route.route),
          ],
        ),

        // Failed or diff percentage badge
        if (routeStatus == DiffStatus.failed)
          span(
            classes: 'vd-badge vd-badge-failed',
            attributes: {
              'style': 'font-size: 9px; padding: 1px 5px; margin-left: 4px;',
              if (route.errorMessage != null) 'title': route.errorMessage!,
            },
            const [.text('FAILED')],
          )
        else if (route.hasDiff && routeStatus != DiffStatus.unchanged)
          span(
            classes: 'vd-badge vd-badge-${routeStatus.name}',
            attributes: const {
              'style': 'font-size: 9px; padding: 1px 5px; margin-left: 4px;',
            },
            [
              .text('${route.maxDiffPercentage.toStringAsFixed(1)}%'),
            ],
          ),

        if (route.hasHeaderDiff)
          const span(
            classes: 'vd-badge',
            attributes: {
              'style':
                  'font-size: 8px; padding: 1px 4px; margin-left: 3px; '
                  'background: rgba(14, 165, 233, 0.15); color: #0284c7;',
              'title':
                  'Metadata (title, canonical, or meta tags) has differences',
            },
            [.text('META')],
          ),
      ],
    );
  }
}
