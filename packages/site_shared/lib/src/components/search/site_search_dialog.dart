// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

import '../../../components/common/icon.dart';
import '../../../material_symbols.dart';
import '../../../util.dart';
import '../../search/pagefind_client.dart';

/// Drop-in `@client` search button and modal dialog powered by Pagefind.
///
/// For use inside an existing `@client` component (such as a client-hydrated
/// header) or when supplying custom component builders, use
/// [SiteSearchDialogView] instead to avoid nested `@client` hydration
/// boundaries.
@client
final class SiteSearchDialog extends StatelessComponent {
  const SiteSearchDialog({
    super.key,
    this.bundlePath = '/pagefind/',
    this.mergedIndexes = const [],
    this.triggerLabel = 'Search',
    this.triggerAriaLabel = 'Search the site',
    this.placeholder = 'Search...',
    this.crossSiteToggleLabel,
    this.initialIncludeCrossSite = false,
    this.allSitesSearchUrl,
    this.allSitesSearchLabel = 'Search more sites',
    this.devBuildCommand = 'dart run dash_site build',
    this.enableSlashShortcut = true,
    this.openFromQueryParam = false,
    this.maxResults = 16,
    this.visibleFilterKeys,
  });

  final String bundlePath;

  /// Serialized list of [SearchIndexSource.toMap] entries for cross-site
  /// Pagefind index merging.
  final List<Map<String, Object?>> mergedIndexes;

  final String triggerLabel;
  final String triggerAriaLabel;
  final String placeholder;

  /// Label for the optional toggle that merges `optional` [mergedIndexes]
  /// (e.g. `'Include Dart (dart.dev)'` or `'Include Flutter sites'`).
  final String? crossSiteToggleLabel;

  /// Whether optional cross-site indexes start enabled.
  final bool initialIncludeCrossSite;

  final String? allSitesSearchUrl;
  final String allSitesSearchLabel;
  final String devBuildCommand;
  final bool enableSlashShortcut;
  final bool openFromQueryParam;
  final int maxResults;

  /// Optional list of Pagefind filter facet keys to display as chips and
  /// result badges. When `null`, all facets are shown.
  final List<String>? visibleFilterKeys;

  @override
  Component build(BuildContext context) {
    return SiteSearchDialogView(
      bundlePath: bundlePath,
      mergedIndexes: [
        for (final entry in mergedIndexes) SearchIndexSource.fromMap(entry),
      ],
      triggerLabel: triggerLabel,
      triggerAriaLabel: triggerAriaLabel,
      placeholder: placeholder,
      crossSiteToggleLabel: crossSiteToggleLabel,
      initialIncludeCrossSite: initialIncludeCrossSite,
      allSitesSearchUrl: allSitesSearchUrl,
      allSitesSearchLabel: allSitesSearchLabel,
      devBuildCommand: devBuildCommand,
      enableSlashShortcut: enableSlashShortcut,
      openFromQueryParam: openFromQueryParam,
      maxResults: maxResults,
      visibleFilterKeys: visibleFilterKeys,
    );
  }
}

/// Unannotated search button and accessible Pagefind modal dialog.
///
/// Renders a trigger button plus a top-layer `<dialog>` with `aria-live`
/// result announcements, facet filter chips, an optional cross-site search
/// toggle, sub-result deep-links, and keyboard shortcuts (`⌘K` / `Ctrl+K`, `/`).
final class SiteSearchDialogView extends StatefulComponent {
  const SiteSearchDialogView({
    super.key,
    this.bundlePath = '/pagefind/',
    this.mergedIndexes = const [],
    this.triggerLabel = 'Search',
    this.triggerAriaLabel = 'Search the site',
    this.placeholder = 'Search...',
    this.crossSiteToggleLabel,
    this.initialIncludeCrossSite = false,
    this.allSitesSearchUrl,
    this.allSitesSearchLabel = 'Search more sites',
    this.devBuildCommand = 'dart run dash_site build',
    this.enableSlashShortcut = true,
    this.openFromQueryParam = false,
    this.maxResults = 16,
    this.visibleFilterKeys,
    this.trigger,
  });

  final String bundlePath;
  final List<SearchIndexSource> mergedIndexes;
  final String triggerLabel;
  final String triggerAriaLabel;
  final String placeholder;
  final String? crossSiteToggleLabel;
  final bool initialIncludeCrossSite;
  final String? allSitesSearchUrl;
  final String allSitesSearchLabel;
  final String devBuildCommand;
  final bool enableSlashShortcut;
  final bool openFromQueryParam;
  final int maxResults;
  final List<String>? visibleFilterKeys;

  /// Optional custom trigger builder receiving `(openDialog, shortcutLabel)`.
  final Component Function(void Function() open, String shortcutLabel)? trigger;

  @override
  State<SiteSearchDialogView> createState() => _SiteSearchDialogViewState();
}

final class _SiteSearchDialogViewState extends State<SiteSearchDialogView> {
  static int _nextInstanceId = 0;

  late final int _instanceId = _nextInstanceId++;
  String get _dialogId => 'site-search-dialog-$_instanceId';
  String get _inputId => 'site-search-input-$_instanceId';
  String _hitId(int index) => 'site-search-hit-$_instanceId-$index';

  late PagefindClient _client;
  StreamSubscription<web.KeyboardEvent>? _shortcuts;
  web.HTMLElement? _previouslyFocused;

  bool _open = false;
  bool _shown = false;
  bool _loadingIndex = false;
  bool _searching = false;
  bool _missingDevIndex = false;
  late bool _includeCrossSite = component.initialIncludeCrossSite;
  String? _error;

  String _query = '';
  int _selected = 0;
  int _searchSeq = 0;
  bool _isApple = true;

  List<SearchHit> _hits = const [];
  int _totalCount = 0;
  Map<String, Map<String, int>> _availableFilters = const {};
  final Map<String, Set<String>> _selectedFilters = {};

  bool get _hasOptionalIndexes =>
      component.mergedIndexes.any((indexSource) => indexSource.optional);

  @override
  void initState() {
    super.initState();
    if (kIsWeb && component.openFromQueryParam) {
      final allParam = Uri.base.queryParameters['all']?.toLowerCase();
      if (allParam == '1' || allParam == 'true') {
        _includeCrossSite = true;
      }
    }

    _client = PagefindClient(
      bundlePath: component.bundlePath,
      mergedIndexes: component.mergedIndexes,
      includeOptionalIndexes: _includeCrossSite,
    );
    if (!kIsWeb) return;

    _isApple = RegExp(
      'Mac|iPhone|iPad|iPod',
    ).hasMatch(web.window.navigator.platform);
    _shortcuts = web.window.onKeyDown.listen(_onGlobalKey);

    if (component.openFromQueryParam) {
      final q = Uri.base.queryParameters['q']?.trim();
      final allParam = Uri.base.queryParameters['all']?.toLowerCase();
      if ((q != null && q.isNotEmpty) ||
          allParam == '1' ||
          allParam == 'true') {
        context.binding.addPostFrameCallback(() {
          if (!mounted) return;
          _openDialog(initialQuery: q ?? '');
        });
      }
    }
  }

  @override
  void didUpdateComponent(covariant SiteSearchDialogView oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.bundlePath != component.bundlePath ||
        !_sameIndexSources(
          oldComponent.mergedIndexes,
          component.mergedIndexes,
        )) {
      _client = PagefindClient(
        bundlePath: component.bundlePath,
        mergedIndexes: component.mergedIndexes,
        includeOptionalIndexes: _includeCrossSite,
      );
      _availableFilters = const {};
      _selectedFilters.clear();
      if (_open) {
        unawaited(_initFilters());
        if (_query.trim().isNotEmpty) {
          unawaited(_runSearch(_query));
        }
      }
    }
  }

  static bool _sameIndexSources(
    List<SearchIndexSource> a,
    List<SearchIndexSource> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].bundlePath != b[i].bundlePath ||
          a[i].baseUrl != b[i].baseUrl ||
          a[i].optional != b[i].optional) {
        return false;
      }
    }
    return true;
  }

  @override
  void dispose() {
    unawaited(_shortcuts?.cancel());
    super.dispose();
  }

  void _onGlobalKey(web.KeyboardEvent event) {
    final key = event.key.toLowerCase();

    if (_open) {
      if (key == 'escape') {
        event.preventDefault();
        _close();
      }
      return;
    }

    final shortcut = key == 'k' && (event.metaKey || event.ctrlKey);
    final hasInPageSearchField =
        web.document.body?.classList.contains('open_menu') == true &&
            web.document
                    .getElementById('sidenav')
                    ?.querySelector('.search-field') !=
                null ||
        web.document
                .getElementById('in-content-search')
                ?.querySelector('.search-field') !=
            null;
    final slash =
        component.enableSlashShortcut &&
        event.key == '/' &&
        !event.ctrlKey &&
        !event.metaKey &&
        !event.altKey &&
        !hasInPageSearchField &&
        !_isTypingTarget(event.target);

    if (!shortcut && !slash) return;

    event.preventDefault();
    _openDialog();
  }

  static bool _isTypingTarget(web.EventTarget? target) {
    if (target == null || !target.isA<web.HTMLElement>()) return false;
    final element = target as web.HTMLElement;
    return element.isContentEditable ||
        element.tagName == 'INPUT' ||
        element.tagName == 'TEXTAREA' ||
        element.tagName == 'SELECT';
  }

  void _openDialog({String initialQuery = ''}) {
    if (_open) return;

    final active = web.document.activeElement;
    _previouslyFocused = active != null && active.isA<web.HTMLElement>()
        ? active as web.HTMLElement
        : null;

    setState(() {
      _open = true;
      _shown = false;
      _selected = 0;
      _error = null;
      _missingDevIndex = false;
      _query = initialQuery;
      _hits = const [];
      _totalCount = 0;
    });

    unawaited(_initFilters());
    if (initialQuery.isNotEmpty) {
      unawaited(_runSearch(initialQuery));
    }

    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      final node = _dialogNode;
      if (node != null && !node.open) {
        node.showModal();
        setState(() => _shown = true);
      }
      final inputNode = _inputNode;
      if (inputNode != null) {
        if (initialQuery.isNotEmpty) {
          inputNode.value = initialQuery;
        }
        inputNode.focus();
      }
    });
  }

  void _close({bool restoreFocus = true}) {
    if (!_open) return;
    _dialogNode?.close();
    final restoreTarget = restoreFocus ? _previouslyFocused : null;
    _previouslyFocused = null;
    setState(() {
      _open = false;
      _shown = false;
    });
    if (restoreTarget != null) {
      context.binding.addPostFrameCallback(() {
        if (!mounted) return;
        // JS interop extension type methods cannot be torn off.
        // ignore: unnecessary_lambdas
        restoreTarget.focus();
      });
    }
  }

  web.HTMLDialogElement? get _dialogNode =>
      web.document.getElementById(_dialogId) as web.HTMLDialogElement?;

  web.HTMLInputElement? get _inputNode =>
      web.document.getElementById(_inputId) as web.HTMLInputElement?;

  Future<void> _initFilters() async {
    if (_availableFilters.isNotEmpty || _loadingIndex) return;
    setState(() {
      _loadingIndex = true;
      _error = null;
      _missingDevIndex = false;
    });

    try {
      final filters = await _client.loadFilters();
      if (!mounted) return;
      setState(() {
        _availableFilters = filters;
        _loadingIndex = false;
      });
    } catch (error) {
      if (!mounted) return;
      final message = '$error';
      setState(() {
        _loadingIndex = false;
        _missingDevIndex =
            message.contains('404') || message.contains('Failed to fetch');
        _error = 'Could not load search index ($error).';
      });
    }
  }

  Future<void> _toggleCrossSite() async {
    final next = !_includeCrossSite;
    setState(() {
      _includeCrossSite = next;
      _searching = _query.trim().isNotEmpty;
      _selectedFilters.clear();
      _error = null;
    });

    try {
      await _client.setOptionalIndexesEnabled(next);
      final filters = await _client.loadFilters();
      if (!mounted) return;
      setState(() {
        _availableFilters = filters;
      });
      if (_query.trim().isNotEmpty) {
        await _runSearch(_query);
      } else {
        setState(() => _searching = false);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _error = 'Could not update search scope ($error).';
      });
    }
  }

  Future<void> _runSearch(String query) async {
    final seq = ++_searchSeq;
    _query = query;
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _searching = false;
        _selected = 0;
        _hits = const [];
        _totalCount = 0;
      });
      return;
    }

    setState(() {
      _searching = true;
      _error = null;
    });

    try {
      final filterParam = {
        for (final entry in _selectedFilters.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value.toList(),
      };
      final response = await _client.debouncedSearch(
        trimmed,
        filters: filterParam,
        maxResults: component.maxResults,
      );
      if (!mounted || seq != _searchSeq || response == null) return;

      setState(() {
        _searching = false;
        _selected = 0;
        _hits = response.hits;
        _totalCount = response.totalCount;
        _availableFilters = response.filters;
      });
    } catch (error) {
      if (!mounted || seq != _searchSeq) return;
      final message = '$error';
      setState(() {
        _searching = false;
        _missingDevIndex =
            message.contains('404') || message.contains('Failed to fetch');
        _error = 'Search failed ($error).';
      });
    }
  }

  void _toggleFilter(String facet, String value) {
    final set = _selectedFilters.putIfAbsent(facet, () => <String>{});
    setState(() {
      if (!set.add(value)) {
        set.remove(value);
      }
    });
    if (_query.trim().isNotEmpty) {
      unawaited(_runSearch(_query));
    }
  }

  void _move(int delta) {
    if (_hits.isEmpty) return;
    setState(() {
      _selected = (_selected + delta) % _hits.length;
      if (_selected < 0) _selected += _hits.length;
    });
    _scrollSelectedIntoView();
  }

  void _scrollSelectedIntoView() {
    if (!kIsWeb) return;
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      web.document
          .getElementById(_hitId(_selected))
          ?.scrollIntoView({'block': 'nearest'}.jsify()!);
    });
  }

  void _openSelected() {
    if (_selected >= _hits.length) return;
    final targetUrl = _hits[_selected].url;
    _close(restoreFocus: !targetUrl.startsWith('#'));
    web.window.location.href = targetUrl;
  }

  void _onInputKey(web.Event event) {
    if (!event.isA<web.KeyboardEvent>()) return;
    final keyEvent = event as web.KeyboardEvent;
    if (keyEvent.isComposing) return;
    switch (keyEvent.key) {
      case 'ArrowDown':
        event.preventDefault();
        _move(1);
      case 'ArrowUp':
        event.preventDefault();
        _move(-1);
      case 'Enter':
        event.preventDefault();
        _openSelected();
    }
  }

  String get _shortcutLabel => _isApple ? '⌘K' : 'Ctrl K';

  @override
  Component build(BuildContext context) {
    return Component.fragment([
      component.trigger?.call(_openDialog, _shortcutLabel) ?? _defaultTrigger(),
      if (_open) _dialog(),
    ]);
  }

  Component _defaultTrigger() {
    return button(
      classes: 'site-search-trigger',
      attributes: {
        'type': 'button',
        'aria-label': component.triggerAriaLabel,
        'aria-keyshortcuts': component.enableSlashShortcut
            ? 'Meta+K Control+K /'
            : 'Meta+K Control+K',
      },
      onClick: _openDialog,
      [
        const Icon(MaterialSymbols.search),
        span(classes: 'site-search-trigger-label', [
          Component.text(component.triggerLabel),
        ]),
        Component.element(
          tag: 'kbd',
          classes: 'site-search-trigger-keys',
          children: [Component.text(_shortcutLabel)],
        ),
      ],
    );
  }

  Component _dialog() {
    return dialog(
      id: _dialogId,
      open: _shown,
      classes: 'site-search-dialog',
      attributes: const {
        'aria-label': 'Site search',
      },
      events: {
        'click': (event) {
          if ((event.target as web.Element?)?.id == _dialogId) _close();
        },
        'cancel': (event) {
          event.preventDefault();
          _close();
        },
      },
      [
        div(classes: 'site-search-panel', [
          div(classes: 'site-search-field', [
            const Icon(MaterialSymbols.search),
            input(
              id: _inputId,
              type: InputType.search,
              attributes: {
                'aria-label': 'Search query',
                'placeholder': component.placeholder,
                'autocomplete': 'off',
                'spellcheck': 'false',
              },
              onInput: (String value) {
                unawaited(_runSearch(value));
              },
              events: {'keydown': _onInputKey},
            ),
            button(
              classes: 'site-search-dismiss',
              attributes: const {
                'type': 'button',
                'aria-label': 'Close search',
              },
              onClick: _close,
              const [
                span(classes: 'site-search-dismiss-label', [
                  Component.text('Esc'),
                ]),
                span(classes: 'site-search-dismiss-icon', [
                  Icon(MaterialSymbols.close),
                ]),
              ],
            ),
          ]),
          if (_query.trim().isNotEmpty && _availableFilters.isNotEmpty)
            _filterBar(),
          div(
            classes: 'site-search-sr-only',
            attributes: const {'aria-live': 'polite', 'role': 'status'},
            [Component.text(_statusAnnouncement)],
          ),
          div(classes: 'site-search-results', [_results()]),
          _footer(),
        ]),
      ],
    );
  }

  String get _statusAnnouncement {
    if (_error != null) return _error!;
    if (_loadingIndex || _searching || _query.trim().isEmpty) return '';
    if (_hits.isEmpty) return 'No results for $_query.';
    final noun = _totalCount == 1 ? 'result' : 'results';
    if (_totalCount == _hits.length) {
      return '$_totalCount $noun for $_query.';
    }
    return '$_totalCount $noun for $_query. Showing ${_hits.length}.';
  }

  Component _filterBar() {
    final chips = <Component>[];
    final allowedKeys = component.visibleFilterKeys;
    for (final facetEntry in _availableFilters.entries) {
      final facet = facetEntry.key;
      if (allowedKeys != null && !allowedKeys.contains(facet)) continue;
      final selected = _selectedFilters[facet] ?? const <String>{};
      for (final valueEntry in facetEntry.value.entries) {
        final value = valueEntry.key;
        final count = valueEntry.value;
        final isSelected = selected.contains(value);
        if (count == 0 && !isSelected) continue;
        chips.add(
          button(
            classes: [
              'site-search-filter-chip',
              if (isSelected) 'selected',
            ].toClasses,
            attributes: {
              'type': 'button',
              'aria-pressed': isSelected ? 'true' : 'false',
            },
            events: {
              'mousedown': (event) => event.preventDefault(),
            },
            onClick: () => _toggleFilter(facet, value),
            [
              Component.text(value),
              span(classes: 'site-search-filter-count', [
                Component.text('$count'),
              ]),
            ],
          ),
        );
      }
    }

    if (chips.isEmpty) return const Component.empty();
    return div(
      classes: 'site-search-filters',
      attributes: const {'role': 'group', 'aria-label': 'Filter results'},
      chips,
    );
  }

  Component _results() {
    if (_missingDevIndex) {
      return _statePanel('dev-missing', [
        p([
          const Component.text('Search index not built locally yet. Run '),
          code([Component.text(component.devBuildCommand)]),
          const Component.text(' to generate it.'),
        ]),
      ]);
    }
    if (_error case final error?) {
      return _statePanel('error', [Component.text(error)]);
    }
    if (_loadingIndex && _query.trim().isEmpty) {
      return _statePanel('loading', const [
        Component.text('Loading search index…'),
      ]);
    }
    if (_query.trim().isEmpty) {
      return _statePanel('idle', [
        const Component.text('Type to search documentation and guides.'),
      ]);
    }
    if (_searching && _hits.isEmpty) {
      return _statePanel('loading', const [Component.text('Searching…')]);
    }
    if (_hits.isEmpty) {
      return _statePanel('no-results', [
        Component.text('No matches for “$_query”.'),
        if (_hasOptionalIndexes &&
            !_includeCrossSite &&
            component.crossSiteToggleLabel != null)
          p(classes: 'site-search-fallback', [
            button(
              classes: 'site-search-cross-site-cta',
              attributes: const {'type': 'button'},
              onClick: () => unawaited(_toggleCrossSite()),
              [Component.text(component.crossSiteToggleLabel!)],
            ),
          ])
        else if (_allSitesSearchHref case final url?)
          p(classes: 'site-search-fallback', [
            a(href: url, [Component.text(component.allSitesSearchLabel)]),
          ]),
      ]);
    }

    return ul(
      classes: 'site-search-hit-list',
      attributes: const {'aria-label': 'Search results'},
      [
        for (final (index, hit) in _hits.indexed)
          li(
            id: _hitId(index),
            classes: 'site-search-hit-item',
            attributes: {
              if (index == _selected) 'data-selected': 'true',
            },
            events: {
              'mouseenter': (_) {
                if (_selected != index) {
                  setState(() => _selected = index);
                }
              },
            },
            [
              a(
                href: hit.url,
                classes: 'site-search-hit',
                onClick: () => _close(restoreFocus: !hit.url.startsWith('#')),
                [
                  div(classes: 'site-search-hit-header', [
                    span(classes: 'site-search-hit-title', [
                      Component.text(hit.title),
                    ]),
                    for (final badge in _badgesFor(hit))
                      span(classes: 'site-search-hit-badge', [
                        Component.text(badge),
                      ]),
                  ]),
                  if (hit.excerptSegments.isNotEmpty)
                    div(classes: 'site-search-hit-snippet', [
                      ..._renderExcerpt(hit.excerptSegments),
                    ]),
                ],
              ),
              if (hit.subResults.isNotEmpty)
                div(classes: 'site-search-subresults', [
                  for (final sub in hit.subResults.take(2))
                    a(
                      href: sub.url,
                      classes: 'site-search-subresult',
                      onClick: () =>
                          _close(restoreFocus: !sub.url.startsWith('#')),
                      [
                        span(classes: 'site-search-subresult-title', [
                          Component.text('# ${sub.title}'),
                        ]),
                      ],
                    ),
                ]),
            ],
          ),
      ],
    );
  }

  String? get _allSitesSearchHref {
    final base = component.allSitesSearchUrl;
    if (base == null) return null;
    final trimmed = _query.trim();
    if (trimmed.isEmpty) return base;
    final separator = base.contains('?') ? '&' : '?';
    return '$base${separator}q=${Uri.encodeQueryComponent(trimmed)}';
  }

  List<String> _badgesFor(SearchHit hit) {
    final badges = <String>[];
    final allowedKeys = component.visibleFilterKeys;
    for (final entry in hit.filters.entries) {
      if (allowedKeys != null && !allowedKeys.contains(entry.key)) continue;
      badges.addAll(entry.value);
    }
    return badges;
  }

  List<Component> _renderExcerpt(List<SearchExcerptSegment> segments) => [
    for (final segment in segments)
      if (segment.isHighlight)
        Component.element(tag: 'mark', children: [Component.text(segment.text)])
      else
        Component.text(segment.text),
  ];

  Component _statePanel(String state, List<Component> children) => div(
    classes: 'site-search-empty',
    attributes: {'data-state': state},
    children,
  );

  List<Component> _footerShortcutHints() {
    return const [
      div(classes: 'site-search-shortcuts', [
        span([
          Component.element(tag: 'kbd', children: [Component.text('↑')]),
          Component.element(tag: 'kbd', children: [Component.text('↓')]),
          Component.text(' navigate'),
        ]),
        span([
          Component.element(tag: 'kbd', children: [Component.text('↵')]),
          Component.text(' open'),
        ]),
        span([
          Component.element(tag: 'kbd', children: [Component.text('esc')]),
          Component.text(' close'),
        ]),
      ]),
    ];
  }

  Component _footer() => div(classes: 'site-search-footer', [
    ..._footerShortcutHints(),
    div(classes: 'site-search-footer-actions', [
      if (_hasOptionalIndexes && component.crossSiteToggleLabel != null)
        button(
          classes: [
            'site-search-cross-site-toggle',
            if (_includeCrossSite) 'active',
          ].toClasses,
          attributes: {
            'type': 'button',
            'role': 'switch',
            'aria-checked': _includeCrossSite ? 'true' : 'false',
          },
          events: {
            'mousedown': (event) => event.preventDefault(),
          },
          onClick: () => unawaited(_toggleCrossSite()),
          [
            const span(classes: 'site-search-toggle-track', [
              span(classes: 'site-search-toggle-thumb', []),
            ]),
            Component.text(component.crossSiteToggleLabel!),
          ],
        ),
      if (_allSitesSearchHref case final url?)
        a(href: url, classes: 'site-search-all-link', [
          Component.text(component.allSitesSearchLabel),
        ]),
    ]),
  ]);
}
