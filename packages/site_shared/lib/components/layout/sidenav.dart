// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../material_symbols.dart';
import '../../src/models/sidenav_model.dart';
import '../../util.dart';
import '../common/client/expandable.dart';
import '../common/icon.dart';

/// A top-level destination link displayed at the top of [DashSideNav].
final class SideNavTopItem {
  const SideNavTopItem({
    required this.href,
    required this.label,
    required this.icon,
    this.active = false,
  });

  final String href;
  final String label;
  final IconData icon;
  final bool active;
}

/// The site-wide side navigation menu.
final class DashSideNav extends StatelessComponent {
  const DashSideNav({
    super.key,
    required this.navEntries,
    required this.currentPageUrl,
    this.topNavItems = const [],
    this.leading,
    this.rootParentId = 'sidenav',
    this.wrapInNav = true,
    this.navListClasses,
    this.emptyClass = false,
    this.showTopDivider = false,
    this.expanderIcon = MaterialSymbols.keyboard_arrow_down,
  });

  final List<NavEntry> navEntries;

  /// The URL of the current page to mark as active, alongside its ancestors.
  final String currentPageUrl;

  /// Top-level site section links shown above the hierarchical [navEntries].
  final List<SideNavTopItem> topNavItems;

  /// Optional component rendered at the top of `#sidenav`.
  final Component? leading;

  /// Prefix used when generating collapsible IDs (`$rootParentId-1`, ...).
  final String rootParentId;

  /// Whether to wrap the top-level [_SideNavLevel] in a `<nav>` element.
  final bool wrapInNav;

  /// Optional CSS classes for the top-level [_SideNavLevel] `<ul>`.
  final String? navListClasses;

  /// Whether to add the `'empty'` class when [navEntries] is empty.
  final bool emptyClass;

  /// Whether to include a divider before [topNavItems].
  final bool showTopDivider;

  /// Icon displayed on collapsible section triggers.
  final IconData expanderIcon;

  @override
  Component build(BuildContext context) {
    final navLevel = _SideNavLevel(
      entries: navEntries,
      parentId: rootParentId,
      currentLevel: 0,
      possiblyActive: true,
      currentPageUrl: currentPageUrl,
      activePath: _ActiveNavigationPath.findActive(
        entries: navEntries,
        currentPageUrl: currentPageUrl,
      ),
      classes: navListClasses,
      expanderIcon: expanderIcon,
    );

    return div(
      id: 'sidenav',
      classes: emptyClass && navEntries.isEmpty ? 'empty' : null,
      [
        ?leading,
        if (topNavItems.isNotEmpty)
          ul(classes: 'navbar-nav', [
            if (showTopDivider) const _SideNavDivider(),
            for (final item in topNavItems) _TopNavItem(item),
            const _SideNavDivider(),
          ]),
        if (wrapInNav) nav([navLevel]) else navLevel,
      ],
    );
  }
}

final class _TopNavItem extends StatelessComponent {
  const _TopNavItem(this.item);

  final SideNavTopItem item;

  @override
  Component build(BuildContext _) => li(classes: 'nav-item', [
    a(
      href: item.href,
      classes: ['nav-button', if (item.active) 'active'].toClasses,
      [
        Icon(item.icon),
        .text(item.label),
      ],
    ),
  ]);
}

final class _SideNavLevel extends StatelessComponent {
  const _SideNavLevel({
    required this.entries,
    required this.parentId,
    required this.currentLevel,
    required this.possiblyActive,
    required this.currentPageUrl,
    required this.activePath,
    required this.expanderIcon,
    this.classes,
    this.id,
  });

  final List<NavEntry> entries;
  final String parentId;
  final int currentLevel;
  final bool possiblyActive;
  final String currentPageUrl;
  final _ActiveNavigationPath activePath;
  final IconData expanderIcon;
  final String? classes;
  final String? id;

  @override
  Component build(BuildContext _) => ul(
    classes: classes,
    id: id,
    [
      for (var entryIndex = 0; entryIndex < entries.length; entryIndex++)
        _componentFromEntry(entryIndex),
    ],
  );

  /// Builds the component that corresponds to the entry at
  /// the specified [entryIndex] in [entries].
  Component _componentFromEntry(int entryIndex) {
    final entry = entries[entryIndex];

    late final isInActivePath =
        possiblyActive &&
        activePath.isIndexActiveAtLevel(entryIndex, currentLevel);

    return switch (entry) {
      NavDivider() => const _SideNavDivider(),
      NavHeader(:final title) => _SideNavHeader(title: title),
      NavSection() => _SideNavCollapsibleSection(
        section: entry,
        id: _generateChildId(entryIndex),
        isInActivePath: isInActivePath,
        currentLevel: currentLevel,
        currentPageUrl: currentPageUrl,
        activePath: activePath,
        expanderIcon: expanderIcon,
      ),
      NavLink() => _SideNavLink(
        entry,
        isActive: isInActivePath && activePath.isLeafAt(currentLevel),
        leadingIconId: currentLevel == 0 ? entry.icon : null,
      ),
    };
  }

  String _generateChildId(int entryIndex) => '$parentId-${entryIndex + 1}';
}

final class _SideNavDivider extends StatelessComponent {
  const _SideNavDivider();

  @override
  Component build(BuildContext _) => const li(
    attributes: {'aria-hidden': 'true'},
    [div(classes: 'sidenav-divider', [])],
  );
}

final class _SideNavHeader extends StatelessComponent {
  const _SideNavHeader({required this.title});

  final String title;

  @override
  Component build(BuildContext _) => li(classes: 'nav-header', [.text(title)]);
}

final class _SideNavCollapsibleSection extends StatelessComponent {
  const _SideNavCollapsibleSection({
    required this.section,
    required this.id,
    required this.isInActivePath,
    required this.currentLevel,
    required this.currentPageUrl,
    required this.activePath,
    required this.expanderIcon,
  });

  final NavSection section;
  final String id;
  final bool isInActivePath;
  final int currentLevel;
  final String currentPageUrl;
  final _ActiveNavigationPath activePath;
  final IconData expanderIcon;

  @override
  Component build(BuildContext _) {
    // Determine if children should be shown based on hiddenChildren setting.
    final shouldShowChildren = _shouldShowChildren();
    final showIcon = currentLevel == 0 && section.icon != null;

    if (!shouldShowChildren) {
      // When hiddenChildren is true and path doesn't match,
      // render as a sidenav link if a permalink exists, otherwise as text.
      return section.permalink != null
          ? _SideNavLink(
              NavLink(
                section.title,
                section.permalink!,
                icon: section.icon,
              ),
              isActive: isInActivePath,
              leadingIconId: currentLevel == 0 ? section.icon : null,
            )
          : li(classes: 'nav-item', [
              span(classes: 'nav-link', [
                if (showIcon)
                  Icon(
                    MaterialSymbols.byName(section.icon!),
                    classes: const ['leading'],
                  ),
                .text(section.title),
              ]),
            ]);
    }

    final expanded = isInActivePath || section.expanded;
    return Expandable(
      initiallyExpanded: expanded,
      child: li(classes: 'nav-item', [
        Trigger(
          child: button(
            classes: [
              'nav-link',
              if (isInActivePath) 'active',
              'collapsible',
            ].toClasses,
            attributes: {
              'role': 'button',
              'aria-controls': id,
            },
            [
              div([
                if (showIcon)
                  Icon(
                    MaterialSymbols.byName(section.icon!),
                    classes: const ['leading'],
                  ),
                span([.text(section.title)]),
              ]),
              Icon(expanderIcon, classes: const ['expander']),
            ],
          ),
        ),
        _SideNavLevel(
          entries: section.children,
          parentId: id,
          currentLevel: currentLevel + 1,
          possiblyActive: isInActivePath,
          currentPageUrl: currentPageUrl,
          activePath: activePath,
          expanderIcon: expanderIcon,
          classes: 'nav',
          id: id,
        ),
      ]),
    );
  }

  /// Determines whether children should be shown for this section.
  ///
  /// If [NavSection.hiddenChildren] is true, children are only shown
  /// when the current page URL matches or is under the section's permalink.
  bool _shouldShowChildren() {
    if (!section.hiddenChildren) {
      return true;
    }

    final permalink = section.permalink;
    if (permalink == null) {
      // No permalink to match against, show children.
      return true;
    }

    // Normalize the permalink to ensure it starts with '/'.
    final normalizedPermalink = _normalizePermalink(permalink);

    // Show children if the current URL matches or is under this section.
    return currentPageUrl == normalizedPermalink ||
        currentPageUrl.startsWith('$normalizedPermalink/');
  }
}

final class _SideNavLink extends StatelessComponent {
  const _SideNavLink(
    this.link, {
    this.isActive = false,
    this.leadingIconId,
  });

  final NavLink link;
  final bool isActive;
  final String? leadingIconId;

  @override
  Component build(BuildContext _) {
    final isExternal = link.permalink.contains('://');
    return li(classes: 'nav-item', [
      a(
        classes: ['nav-link', if (isActive) 'active'].toClasses,
        href: link.permalink,
        target: isExternal ? Target.blank : null,
        attributes: isExternal ? {'rel': 'noopener'} : null,
        [
          div([
            if (leadingIconId != null)
              Icon(
                MaterialSymbols.byName(leadingIconId!),
                classes: const ['leading'],
              ),
            span([.text(link.title)]),
            if (isExternal) const Icon(MaterialSymbols.open_in_new),
          ]),
        ],
      ),
    ]);
  }
}

/// Represents the active navigation path in the sidenav.
final class _ActiveNavigationPath {
  final List<int> _indices;

  const _ActiveNavigationPath(this._indices);

  /// An empty navigation path (no active item).
  static const empty = _ActiveNavigationPath([]);

  /// Finds the active navigation path for the specified [currentPageUrl].
  factory _ActiveNavigationPath.findActive({
    required List<NavEntry> entries,
    required String currentPageUrl,
  }) {
    final permalinkPaths = _collectPermalinkPaths(entries);
    final bestMatch = _findBestMatchingPath(permalinkPaths, currentPageUrl);
    return bestMatch != null ? _ActiveNavigationPath(bestMatch) : empty;
  }

  /// Returns whether the given [index] is active at the specified [level].
  bool isIndexActiveAtLevel(int index, int level) {
    assert(level >= 0);
    return level < _indices.length && _indices[level] == index;
  }

  /// Returns whether the specified [level] represents the
  /// leaf element in the active path.
  bool isLeafAt(int level) =>
      _indices.isNotEmpty && level == _indices.length - 1;

  /// Collects all internal link permalinks and their navigation paths.
  static Map<String, List<int>> _collectPermalinkPaths(
    List<NavEntry> entries, [
    List<int> currentPath = const [],
  ]) {
    final results = <String, List<int>>{};

    for (var entryIndex = 0; entryIndex < entries.length; entryIndex++) {
      final entry = entries[entryIndex];
      final newPath = [...currentPath, entryIndex];

      if (entry
          case NavLink(
            :final permalink,
          )
          when !_isExternalLink(permalink)) {
        final normalizedPermalink = _normalizePermalink(permalink);
        results[normalizedPermalink] = newPath;
      } else if (entry case NavSection(:final children)) {
        results.addAll(_collectPermalinkPaths(children, newPath));
      }
    }

    return results;
  }

  /// Finds the best matching navigation path for the given URL.
  static List<int>? _findBestMatchingPath(
    Map<String, List<int>> permalinkPaths,
    String targetUrl,
  ) {
    String? bestMatchingPermalink;
    List<int>? bestMatchingPath;

    for (final MapEntry(key: permalink, value: path)
        in permalinkPaths.entries) {
      if (_urlMatchesPermalink(targetUrl, permalink)) {
        // Keep the longest (most specific) matching permalink.
        if (bestMatchingPermalink == null ||
            permalink.length > bestMatchingPermalink.length) {
          bestMatchingPermalink = permalink;
          bestMatchingPath = path;
        }
      }
    }

    return bestMatchingPath;
  }

  /// Returns whether the specified [url] matches the specified [permalink],
  /// either exactly or as a parent path.
  static bool _urlMatchesPermalink(String url, String permalink) =>
      url == permalink || url.startsWith('$permalink/');

  /// Returns whether the specified [permalink] is an external link.
  static bool _isExternalLink(String permalink) => permalink.contains('://');
}

/// Normalizes a permalink to ensure it starts with '/'.
String _normalizePermalink(String permalink) =>
    permalink.startsWith('/') ? permalink : '/$permalink';
