// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../models/diff_entry.dart';
import '../models/diff_manifest.dart';
import '../models/diff_route.dart';
import 'canvas.dart';
import 'header.dart';
import 'keyboard.dart';
import 'shortcuts_dialog.dart';
import 'sidebar.dart';

/// An interactive report for reviewing screenshots and page metadata.
class VisualDiffApp extends StatefulComponent {
  /// The report to show, or `null` to load it from the review server.
  final DiffManifest? initialManifest;

  /// Creates a report viewer, optionally with an [initialManifest].
  const VisualDiffApp({this.initialManifest, super.key});

  @override
  State<VisualDiffApp> createState() => _VisualDiffAppState();
}

class _VisualDiffAppState extends State<VisualDiffApp> {
  DiffManifest? manifest;
  String? selectedRoutePath;
  String searchQuery = '';
  String statusFilter = 'all';
  String activeViewport = 'desktop';
  ReviewMode currentMode = .swipe;
  bool sortByChange = true;
  bool isDarkMode = true;
  bool showShortcuts = false;
  String? loadError;

  JSFunction? _keydownListener;

  Map<String, DiffRoute> get routeGroups {
    final currentManifest = manifest;
    if (currentManifest == null) return const {};
    return DiffRoute.groupEntries(currentManifest.entries);
  }

  DiffRoute? get selectedRoute {
    return routeGroups[selectedRoutePath];
  }

  DiffEntry? get selectedEntry {
    return selectedRoute?.entryForViewport(activeViewport);
  }

  @override
  void initState() {
    super.initState();
    manifest = component.initialManifest;

    if (manifest != null) {
      _selectInitialRoute();
    } else if (kIsWeb) {
      unawaited(_loadManifestFromNetwork());
    }

    if (kIsWeb) {
      _setupKeyboardListeners();
    }
  }

  void _setupKeyboardListeners() {
    _keydownListener = ((web.KeyboardEvent e) {
      if (e.key == 'Escape' && isTextFieldFocused) {
        (web.document.activeElement as web.HTMLElement).blur();
        return;
      }
      if (isReservedKeyEvent(e)) return;

      switch (e.key) {
        case '/':
          e.preventDefault();
          (web.document.getElementById('vd-search-input') as web.HTMLElement?)
              ?.focus();
        case '1':
          setState(() => currentMode = .sideBySide);
        case '2':
          setState(() => currentMode = .swipe);
        case '3':
          setState(() => currentMode = .onionSkin);
        case '4':
          setState(() => currentMode = .diffMask);
        case '5':
          setState(() => currentMode = .toggle);
        case '6':
          setState(() => currentMode = .metadata);
        case 'v' || 'V':
          setState(() {
            activeViewport = activeViewport == 'desktop' ? 'mobile' : 'desktop';
          });
        case 'k' || 'ArrowUp':
          e.preventDefault();
          _navigateRelative(-1);
        case 'j' || 'ArrowDown':
          e.preventDefault();
          _navigateRelative(1);
        case 't' || 'T':
          setState(() => isDarkMode = !isDarkMode);
        case '?':
          setState(() => showShortcuts = !showShortcuts);
        case 'Escape':
          if (showShortcuts) {
            setState(() => showShortcuts = false);
          }
      }
    }).toJS;

    web.window.addEventListener('keydown', _keydownListener!);
  }

  @override
  void dispose() {
    if (kIsWeb && _keydownListener != null) {
      web.window.removeEventListener('keydown', _keydownListener!);
    }
    super.dispose();
  }

  Future<void> _loadManifestFromNetwork() async {
    try {
      final response = await web.window
          .fetch(
            '/diff_manifest.json'.toJS,
          )
          .toDart;

      if (!response.ok) {
        throw Exception(
          'The server returned HTTP status ${response.status}.',
        );
      }

      final text = (await response.text().toDart).toDart;
      final json = jsonDecode(text) as Map<String, Object?>;
      final parsed = DiffManifest.fromJson(json);

      setState(() {
        manifest = parsed;
        _selectInitialRoute();
      });
    } catch (error) {
      setState(() => loadError = error.toString());
    }
  }

  void _selectInitialRoute() {
    final routes = filteredRoutes;
    if (routes.isNotEmpty) {
      final initialRoute =
          routes.where((r) => r.hasDiff).firstOrNull ?? routes.first;
      selectedRoutePath = initialRoute.route;
    }
  }

  void _navigateRelative(int delta) {
    final routes = filteredRoutes;
    if (routes.isEmpty) return;

    final currentIndex = selectedRoutePath != null
        ? routes.indexWhere((r) => r.route == selectedRoutePath)
        : -1;

    var newIndex = currentIndex + delta;
    if (newIndex < 0) newIndex = routes.length - 1;
    if (newIndex >= routes.length) newIndex = 0;

    setState(() {
      selectedRoutePath = routes[newIndex].route;
    });
  }

  List<DiffRoute> get filteredRoutes {
    final currentManifest = manifest;
    if (currentManifest == null) return const [];

    final routes = routeGroups.values.where((r) {
      if (statusFilter != 'all' && r.status.name != statusFilter) {
        return false;
      }

      if (searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        if (!r.route.toLowerCase().contains(query)) {
          return false;
        }
      }

      return true;
    }).toList();

    routes.sort((routeA, routeB) {
      if (sortByChange) {
        if (routeA.status != routeB.status) {
          const order = <DiffStatus>[
            .failed,
            .changed,
            .added,
            .removed,
            .unchanged,
          ];
          return order
              .indexOf(routeA.status)
              .compareTo(order.indexOf(routeB.status));
        }
        final diffCmp = routeB.maxDiffPercentage.compareTo(
          routeA.maxDiffPercentage,
        );
        if (diffCmp != 0) return diffCmp;
      }
      return _compareRouteSegments(routeA.route, routeB.route);
    });

    return routes;
  }

  static int _compareRouteSegments(String a, String b) {
    final segsA = a.split('/').where((seg) => seg.isNotEmpty).toList();
    final segsB = b.split('/').where((seg) => seg.isNotEmpty).toList();
    final minLen = segsA.length < segsB.length ? segsA.length : segsB.length;
    for (var i = 0; i < minLen; i++) {
      final cmp = segsA[i].compareTo(segsB[i]);
      if (cmp != 0) return cmp;
    }
    return segsA.length.compareTo(segsB.length);
  }

  @override
  Component build(BuildContext context) {
    final currentManifest = manifest;

    if (currentManifest == null) {
      return div(
        attributes: {
          'data-theme': isDarkMode ? 'dark' : 'light',
          'style':
              'display: flex; height: 100vh; width: 100vw; '
              'align-items: center; justify-content: center; '
              'background: var(--vd-bg); color: var(--vd-text-primary);',
        },
        [
          div(
            attributes: const {
              'style': 'text-align: center; font-size: 14px;',
            },
            [
              span(
                attributes: const {
                  'style':
                      'font-size: 32px; display: block; margin-bottom: 12px;',
                },
                [.text(loadError == null ? '⌛' : '⚠️')],
              ),
              .text(
                loadError == null
                    ? 'Loading the report...'
                    : 'Could not load the report. $loadError',
              ),
            ],
          ),
        ],
      );
    }

    final allRoutesMap = routeGroups;
    final changedRoutesCount = allRoutesMap.values
        .where((r) => r.status == .changed)
        .length;

    return div(
      classes: 'vd-app',
      attributes: {'data-theme': isDarkMode ? 'dark' : 'light'},
      [
        HeaderComponent(
          manifest: currentManifest,
          changedRoutesCount: changedRoutesCount,
          currentMode: currentMode,
          onModeChanged: (m) => setState(() => currentMode = m),
          isDarkMode: isDarkMode,
          onToggleTheme: () => setState(() => isDarkMode = !isDarkMode),
          onOpenShortcuts: () => setState(() => showShortcuts = true),
        ),

        div(classes: 'vd-body', [
          SidebarComponent(
            filteredRoutes: filteredRoutes,
            allRoutes: allRoutesMap,
            selectedRoute: selectedRoute,
            onSelectRoute: (r) => setState(() => selectedRoutePath = r.route),
            searchQuery: searchQuery,
            onSearchChanged: (q) => setState(() => searchQuery = q),
            statusFilter: statusFilter,
            onStatusFilterChanged: (f) => setState(() => statusFilter = f),
            sortByChange: sortByChange,
            onToggleSortByChange: () =>
                setState(() => sortByChange = !sortByChange),
          ),
          CanvasComponent(
            route: selectedRoute,
            entry: selectedEntry,
            activeViewport: activeViewport,
            onViewportChanged: (vp) => setState(() => activeViewport = vp),
            mode: currentMode,
          ),
        ]),

        if (showShortcuts)
          ShortcutsDialog(onClose: () => setState(() => showShortcuts = false)),
      ],
    );
  }
}
