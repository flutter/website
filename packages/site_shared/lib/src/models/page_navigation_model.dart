// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr_content/jaspr_content.dart';

import '../../page_extensions.dart';

/// Extracts table-of-contents and collection navigation metadata for a [Page].
extension GetPageNavigationData on Page {
  /// Returns navigation metadata for this page, or `null` when `showToc` is
  /// explicitly set to `false`.
  PageNavigationData? get navigationData {
    final pageData = data.page;
    final showToc = pageData['showToc'] as bool? ?? true;

    // If 'showToc' was explicitly set to false, hide the toc.
    if (!showToc) return null;

    final tocData = _getTocData(
      data['contentHeaders'] as List<ContentHeader>? ?? const [],
      minLevel: pageData['minTocDepth'] as int? ?? 2,
      maxLevel: pageData['maxTocDepth'] as int? ?? 3,
    );

    final parentTitle = pageData['navigationCollectionTitle'] as String?;
    final parentUrl = pageData['navigationCollectionUrl'] as String?;

    final pageEntries = <PageNavigationEntry>[];
    if (pageData['navigationEntries'] case final List<Object?> entries) {
      for (final entry in entries) {
        if (PageNavigationEntry.fromData(entry) case final entry?) {
          pageEntries.add(entry);
        }
      }
    }

    // If there are less than 2 top-level entries, hide the toc.
    if (tocData.topLevelEntries.length < 2) {
      return PageNavigationData(null, pageEntries, parentTitle, parentUrl);
    }

    return PageNavigationData(tocData, pageEntries, parentTitle, parentUrl);
  }

  TocNavigationData _getTocData(
    List<ContentHeader> headers, {
    required int minLevel,
    required int maxLevel,
  }) {
    final rootEntries = <TocNavigationEntry>[];
    final levelMap = <int, TocNavigationEntry>{};

    for (final header in headers) {
      // Clear entries at this level and below
      // so that they aren't tracked any more.
      for (
        var removeLevel = header.level;
        removeLevel <= maxLevel;
        removeLevel += 1
      ) {
        levelMap.remove(removeLevel);
      }

      final id = header.attributes['id'];
      final classes = header.attributes['class']?.split(' ') ?? [];

      // Check if header should be skipped.
      if (id == null ||
          classes.contains('no_toc') ||
          header.level < minLevel ||
          header.level > maxLevel) {
        continue;
      }

      final entry = TocNavigationEntry(
        id: id,
        text: header.text,
        children: <TocNavigationEntry>[],
      );

      // Check if this is a root level entry.
      if (header.level == minLevel) {
        rootEntries.add(entry);
        levelMap[header.level] = entry;
      } else {
        // Look for parent at exactly one level above.
        if (levelMap[header.level - 1] case final parent?) {
          parent.children.add(entry);
          levelMap[header.level] = entry;
        }
      }
    }

    return TocNavigationData(rootEntries);
  }
}

/// Table-of-contents and sibling page navigation data for a documentation page.
final class PageNavigationData {
  const PageNavigationData(
    this.toc,
    this.pageEntries,
    this.parentTitle,
    this.parentUrl,
  );

  final TocNavigationData? toc;
  final List<PageNavigationEntry> pageEntries;
  final String? parentTitle;
  final String? parentUrl;
}

/// Top-level table-of-contents heading tree for a page.
final class TocNavigationData {
  const TocNavigationData(this.topLevelEntries);

  final List<TocNavigationEntry> topLevelEntries;
}

/// An individual heading entry in the table of contents.
final class TocNavigationEntry {
  const TocNavigationEntry({
    required this.id,
    required this.text,
    this.children = const [],
  });

  final String id;
  final String text;
  final List<TocNavigationEntry> children;
}

/// A link or divider entry in page/sequence navigation (such as prev/next).
final class PageNavigationEntry {
  const PageNavigationEntry({
    required this.title,
    required this.url,
  }) : isDivider = false;

  const PageNavigationEntry.divider({
    required this.title,
  }) : url = '',
       isDivider = true;

  /// Parses a [PageNavigationEntry] from page or collection metadata.
  ///
  /// Accepts both `path` and `url` keys for the target URL.
  static PageNavigationEntry? fromData(Object? data) {
    if (data case {
      'type': 'divider',
      'title': final String title,
    }) {
      return PageNavigationEntry.divider(title: title);
    }

    if (data case {
      'title': final String title,
      'path': final String path,
    }) {
      return PageNavigationEntry(title: title, url: path);
    }

    if (data case {
      'title': final String title,
      'url': final String url,
    }) {
      return PageNavigationEntry(title: title, url: url);
    }

    return null;
  }

  /// Extracts a `url` or `path` string from raw metadata, if present.
  static String? urlFromData(Object? data) => switch (data) {
    {'url': final String url} => url,
    {'path': final String path} => path,
    _ => null,
  };

  final String title;
  final String url;
  final bool isDivider;
}
