// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../models/diff_entry.dart';
import '../models/diff_route.dart';

/// The list of routes and controls for searching, filtering, and sorting.
class SidebarComponent extends StatelessComponent {
  /// The routes to list, in display order.
  final List<DiffRoute> filteredRoutes;

  /// The selected route, or `null` if none is selected.
  final DiffRoute? selectedRoute;

  /// Called with the route that the user selects.
  final ValueChanged<DiffRoute> onSelectRoute;

  /// The text to search for in route paths.
  final String searchQuery;

  /// Called with the new search text when it changes.
  final ValueChanged<String> onSearchChanged;

  /// The name of the status to filter by, or `all` to include every status.
  final String statusFilter;

  /// Called with the status filter that the user selects.
  final ValueChanged<String> onStatusFilterChanged;

  /// Whether to sort routes by status and percentage of changed pixels
  /// instead of alphabetically.
  final bool sortByChange;

  /// Called when the user switches the sort order.
  final VoidCallback onToggleSortByChange;

  /// All routes in the report, keyed by path.
  final Map<String, DiffRoute> allRoutes;

  /// Creates a sidebar that lists [filteredRoutes].
  const SidebarComponent({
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
        .where((r) => r.status == .changed)
        .length;
    final addedRoutes = allRoutesList.where((r) => r.status == .added).length;
    final removedRoutes = allRoutesList
        .where((r) => r.status == .removed)
        .length;
    final failedRoutes = allRoutesList.where((r) => r.status == .failed).length;
    final unchangedRoutes = allRoutesList
        .where((r) => r.status == .unchanged)
        .length;

    final sortLabel = sortByChange
        ? 'Sort routes alphabetically'
        : 'Sort by status and percentage of changed pixels';

    return aside(classes: 'vd-sidebar', [
      div(classes: 'vd-sidebar-search', [
        div(classes: 'vd-search-wrapper', [
          const span(classes: 'vd-search-icon', [.text('🔍')]),
          input(
            id: 'vd-search-input',
            classes: 'vd-search-input',
            type: InputType.text,
            attributes: {
              'placeholder': 'Search routes (/)',
              'aria-label': 'Search routes',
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
                'aria-label': 'Clear search',
                'style':
                    'position: absolute; right: 34px; '
                    'width: 20px; height: 20px; border: none; font-size: 11px;',
              },
              events: {'click': (_) => onSearchChanged('')},
              const [.text('✕')],
            ),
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
                  'title': sortLabel,
                  'aria-label': sortLabel,
                  'style': 'font-size: 13px; width: 24px; height: 24px;',
                },
                events: {'click': (_) => onToggleSortByChange()},
                const [.text('⇅')],
              ),
            ],
          ),
        ]),

        div(classes: 'vd-status-filters', [
          for (final (status, count) in [
            (null, totalUniqueRoutes),
            (DiffStatus.changed, changedRoutes),
            (DiffStatus.failed, failedRoutes),
            (DiffStatus.added, addedRoutes),
            (DiffStatus.removed, removedRoutes),
            (DiffStatus.unchanged, unchangedRoutes),
          ])
            if (count > 0 || status == null)
              button(
                classes: [
                  'vd-filter-pill',
                  if (statusFilter == (status?.name ?? 'all')) 'active',
                ].join(' '),
                events: {
                  'click': (_) => onStatusFilterChanged(status?.name ?? 'all'),
                },
                [
                  .text(status?.label ?? 'All'),
                  span(classes: 'vd-count', [.text('($count)')]),
                ],
              ),
        ]),
      ]),

      div(classes: 'vd-route-list', [
        if (filteredRoutes.isEmpty)
          const div(
            attributes: {
              'style':
                  'padding: 32px 16px; text-align: center; '
                  'color: var(--vd-text-muted); font-size: 13px;',
            },
            [.text('No routes match these filters.')],
          )
        else
          div(classes: 'vd-tree-container', [
            for (final route in filteredRoutes) _buildRouteRow(route),
          ]),
      ]),
    ]);
  }

  Component _buildRouteRow(DiffRoute route) {
    final isSelected = selectedRoute?.route == route.route;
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
        span(
          classes: 'vd-status-dot ${routeStatus.name}',
          attributes: {
            'title': 'Status: ${routeStatus.label}',
          },
          [
            .text(
              routeStatus == .failed
                  ? '⚠'
                  : (routeStatus == .unchanged ? '○' : '●'),
            ),
          ],
        ),

        span(
          classes: 'vd-tree-label',
          attributes: {'title': route.route},
          [
            .text(route.route == '/' ? '/ (home)' : route.route),
          ],
        ),

        if (routeStatus == .failed)
          span(
            classes: 'vd-badge vd-badge-failed',
            attributes: {
              'style': 'font-size: 9px; padding: 1px 5px; margin-left: 4px;',
              'title': ?route.errorMessage,
            },
            [.text(routeStatus.label)],
          )
        else if (route.hasDiff && routeStatus != .unchanged)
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
              'title': 'The page title, canonical URL, or meta tags changed.',
            },
            [.text('Metadata')],
          ),
      ],
    );
  }
}
