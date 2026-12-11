// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr_content/jaspr_content.dart';

import '../../components/tutorial/models/tutorial_model.dart';

/// A page extension for Jaspr Content that adds
/// prev/next chapter navigation to tutorial pages under [pathPrefix].
final class TutorialNavigationExtension implements PageExtension {
  const TutorialNavigationExtension({
    this.pathPrefix = 'learn/pathway/',
    this.nextKey = 'next',
    this.prevKey = 'prev',
    this.urlKey = 'path',
  });

  /// The path prefix identifying tutorial chapter pages.
  final String pathPrefix;

  /// The page metadata key written for the next chapter.
  final String nextKey;

  /// The page metadata key written for the previous chapter.
  final String prevKey;

  /// The URL field key written inside each navigation entry map.
  final String urlKey;

  @override
  Future<List<Node>> apply(Page page, List<Node> nodes) async {
    if (!page.path.startsWith(pathPrefix)) {
      return nodes;
    }

    final tutorial = switch (page.data['tutorial']) {
      final Map<Object?, Object?>? tutorialData when tutorialData != null =>
        TutorialModel.fromMap(tutorialData),
      _ => throw Exception('No tutorial data found.'),
    };

    final normalizedPageUrl = page.url.endsWith('/')
        ? page.url
        : '${page.url}/';

    final allChapters = [
      for (final unit in tutorial.units) ...unit.chapters,
    ];

    final currentChapterIndex = allChapters.indexWhere((chapter) {
      final normalizedUnitUrl = chapter.url.endsWith('/')
          ? chapter.url
          : '${chapter.url}/';
      return normalizedUnitUrl == normalizedPageUrl;
    });

    if (currentChapterIndex == -1) {
      return nodes;
    }

    final nextChapter = allChapters.length > currentChapterIndex + 1
        ? allChapters[currentChapterIndex + 1]
        : null;

    final prevChapter = currentChapterIndex > 0
        ? allChapters[currentChapterIndex - 1]
        : null;

    if (nextChapter == null && prevChapter == null) {
      return nodes;
    }

    page.apply(
      data: {
        'page': {
          if (nextChapter != null)
            nextKey: {'title': nextChapter.title, urlKey: nextChapter.url},
          if (prevChapter != null)
            prevKey: {'title': prevChapter.title, urlKey: prevChapter.url},
        },
      },
    );

    return nodes;
  }
}
