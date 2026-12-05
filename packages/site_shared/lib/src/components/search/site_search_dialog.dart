// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

import '../../../components/common/material_icon.dart';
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
    this.allSitesSearchUrl,
    this.allSitesSearchLabel = 'Search more sites',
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
  final String? allSitesSearchUrl;
  final String allSitesSearchLabel;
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
      allSitesSearchUrl: allSitesSearchUrl,
      allSitesSearchLabel: allSitesSearchLabel,
      enableSlashShortcut: enableSlashShortcut,
      openFromQueryParam: openFromQueryParam,
      maxResults: maxResults,
      visibleFilterKeys: visibleFilterKeys,
    );
  }
}

/// Unannotated search button and accessible Pagefind modal dialog.
///
/// Renders a trigger button plus a top-layer `<dialog>` with ARIA combobox /
/// listbox semantics, `aria-live` result announcements, facet filter chips,
/// sub-result deep-links, and keyboard shortcuts (`⌘K` / `Ctrl+K`, `/`).
final class SiteSearchDialogView extends StatefulComponent {
  const SiteSearchDialogView({
    super.key,
    this.bundlePath = '/pagefind/',
    this.mergedIndexes = const [],
    this.triggerLabel = 'Search',
    this.triggerAriaLabel = 'Search the site',
    this.placeholder = 'Search...',
    this.allSitesSearchUrl,
    this.allSitesSearchLabel = 'Search more sites',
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
  final String? allSitesSearchUrl;
  final String allSitesSearchLabel;
  final bool enableSlashShortcut;
  final bool openFromQueryParam;
  final int maxResults;
  final List<String>? visibleFilterKeys;

  /// Optional custom trigger builder receiving `(openDialog, shortcutLabel)`.
  final Component Function(void Function() open, String shortcutLabel)? trigger;

  @override
  State<SiteSearchDialogView> createState() => _SiteSearchDialogViewState();
}

const _dialogId = 'site-search-dialog';
const _inputId = 'site-search-input';
const _listboxId = 'site-search-listbox';

final class _SiteSearchDialogViewState extends State<SiteSearchDialogView> {
  late final PagefindClient _client;
  StreamSubscription<web.KeyboardEvent>? _shortcuts;
  web.HTMLElement? _previouslyFocused;

  bool _open = false;
  bool _shown = false;
  bool _loadingIndex = false;
  bool _searching = false;
  bool _missingDevIndex = false;
  String? _error;

  String _query = '';
  int _selected = 0;
  int _searchSeq = 0;
  bool _isApple = true;

  List<SearchHit> _hits = const [];
  int _totalCount = 0;
  Map<String, Map<String, int>> _availableFilters = const {};
  final Map<String, Set<String>> _selectedFilters = {};

  @override
  void initState() {
    super.initState();
    _client = PagefindClient(
      bundlePath: component.bundlePath,
      mergedIndexes: component.mergedIndexes,
    );
    if (!kIsWeb) return;

    _isApple = RegExp(
      'Mac|iPhone|iPad|iPod',
    ).hasMatch(web.window.navigator.platform);
    _shortcuts = web.window.onKeyDown.listen(_onGlobalKey);

    if (component.openFromQueryParam) {
      final q = Uri.base.queryParameters['q']?.trim();
      if (q != null && q.isNotEmpty) {
        context.binding.addPostFrameCallback(() {
          _openDialog(initialQuery: q);
        });
      }
    }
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
    _previouslyFocused =
        active != null && active.isA<web.HTMLElement>()
            ? active as web.HTMLElement
            : null;

    setState(() {
      _open = true;
      _shown = false;
      _selected = 0;
      _query = initialQuery;
      _hits = const [];
      _totalCount = 0;
    });

    unawaited(_initFilters());
    if (initialQuery.isNotEmpty) {
      unawaited(_runSearch(initialQuery));
    }

    context.binding.addPostFrameCallback(() {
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

  void _close() {
    if (!_open) return;
    _dialogNode?.close();
    final restoreTarget = _previouslyFocused;
    _previouslyFocused = null;
    setState(() {
      _open = false;
      _shown = false;
    });
    if (restoreTarget != null) {
      // JS interop extension type methods cannot be torn off.
      // ignore: unnecessary_lambdas
      context.binding.addPostFrameCallback(() => restoreTarget.focus());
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
        if (response.filters.isNotEmpty) {
          _availableFilters = response.filters;
        }
      });
    } catch (error) {
      if (!mounted) return;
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
      web.document
          .getElementById('site-search-option-$_selected')
          ?.scrollIntoView({'block': 'nearest'}.jsify()!);
    });
  }

  void _openSelected() {
    if (_selected >= _hits.length) return;
    final targetUrl = _hits[_selected].url;
    _close();
    web.window.location.href = targetUrl;
  }

  void _onInputKey(web.Event event) {
    if (!event.isA<web.KeyboardEvent>()) return;
    switch ((event as web.KeyboardEvent).key) {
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
        'aria-keyshortcuts': 'Meta+K Control+K /',
      },
      onClick: _openDialog,
      [
        const MaterialIcon('search'),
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
    final activeOptionId =
        _hits.isNotEmpty ? 'site-search-option-$_selected' : null;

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
            const MaterialIcon('search'),
            input(
              id: _inputId,
              type: InputType.search,
              attributes: {
                'role': 'combobox',
                'aria-expanded': _hits.isNotEmpty ? 'true' : 'false',
                if (_hits.isNotEmpty) 'aria-controls': _listboxId,
                'aria-autocomplete': 'list',
                'aria-label': 'Search query',
                'aria-activedescendant': ?activeOptionId,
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
                  MaterialIcon('close'),
                ]),
              ],
            ),
          ]),
          if (_query.trim().isNotEmpty && _availableFilters.isNotEmpty)
            _filterBar(),
          div(
            classes: 'site-search-status-sr',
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
    return '$_totalCount results for $_query. Showing ${_hits.length}.';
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
        const p([
          Component.text(
            'Search index not built locally yet. '
            'Run ',
          ),
          code([Component.text('dart run dash_site build')]),
          Component.text(' to generate it.'),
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
        const Component.text('Type to search documentation, guides, and APIs.'),
      ]);
    }
    if (_searching && _hits.isEmpty) {
      return _statePanel('loading', const [Component.text('Searching…')]);
    }
    if (_hits.isEmpty) {
      return _statePanel('no-results', [
        Component.text('No matches for “$_query”.'),
        if (_allSitesSearchHref case final url?)
          p(classes: 'site-search-fallback', [
            a(href: url, [Component.text(component.allSitesSearchLabel)]),
          ]),
      ]);
    }

    return ul(
      id: _listboxId,
      classes: 'site-search-hit-list',
      attributes: const {'role': 'listbox', 'aria-label': 'Search results'},
      [
        for (final (index, hit) in _hits.indexed)
          li(
            id: 'site-search-option-$index',
            classes: 'site-search-hit-item',
            attributes: {
              'role': 'option',
              'aria-selected': index == _selected ? 'true' : 'false',
            },
            [
              div(
                classes: 'site-search-hit',
                attributes: {
                  if (index == _selected) 'data-selected': 'true',
                },
                events: {
                  'mouseenter': (_) => setState(() => _selected = index),
                  'click': (event) {
                    final target = event.target as web.Element?;
                    if (target?.closest('a') != null) return;
                    _close();
                    web.window.location.href = hit.url;
                  },
                },
                [
                  div(classes: 'site-search-hit-header', [
                    a(
                      href: hit.url,
                      classes: 'site-search-hit-title',
                      attributes: const {'tabindex': '-1'},
                      onClick: _close,
                      [Component.text(hit.title)],
                    ),
                    for (final badge in _badgesFor(hit))
                      span(classes: 'site-search-hit-badge', [
                        Component.text(badge),
                      ]),
                  ]),
                  if (hit.excerptSegments.isNotEmpty)
                    div(classes: 'site-search-hit-snippet', [
                      ..._renderExcerpt(hit.excerptSegments),
                    ]),
                  if (hit.subResults.isNotEmpty)
                    div(classes: 'site-search-subresults', [
                      for (final sub in hit.subResults.take(2))
                        a(
                          href: sub.url,
                          classes: 'site-search-subresult',
                          attributes: const {'tabindex': '-1'},
                          onClick: _close,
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

  Component _footer() => div(classes: 'site-search-footer', [
    const div(classes: 'site-search-shortcuts', [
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
    if (_allSitesSearchHref case final url?)
      a(href: url, classes: 'site-search-all-link', [
        Component.text(component.allSitesSearchLabel),
      ]),
  ]);
}
