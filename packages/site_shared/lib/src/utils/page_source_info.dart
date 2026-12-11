// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr_content/jaspr_content.dart';

/// Information about a page's source location and related URLs.
final class PageSourceInfo {
  const PageSourceInfo({
    required this.issueUrl,
    this.sourceUrl,
  });

  /// The URL to create a new issue for this page.
  final String issueUrl;

  /// The URL to view the source of this page on GitHub.
  ///
  /// This will be `null` if the page doesn't have an `inputPath`.
  final String? sourceUrl;
}

/// Convenience getter for resolving GitHub source and issue URLs for a [Page].
extension PageSourceInfoExtension on Page {
  /// Returns the source information for this page.
  PageSourceInfo get sourceInfo {
    final pageUrl = url;
    final pageData = data.page;
    final siteData = data.site;
    final branch = siteData['branch'] as String? ?? 'main';
    final repoLinks = siteData['repo'] as Map<String, Object?>? ?? {};
    final repoUri = Uri.parse(
      repoLinks['this'] as String? ?? 'https://github.com/flutter/website',
    );
    final inputPath = pageData['inputPath'] as String?;
    final siteUrl = siteData['url'] as String? ?? '';

    String? sourceUrl;
    if (inputPath != null) {
      sourceUrl = repoUri
          .replace(
            pathSegments: [
              ...repoUri.pathSegments,
              'blob',
              ...branch.split('/'),
              ...inputPath.split('/'),
            ],
          )
          .toString();
    }

    final issueUri = repoUri.replace(
      pathSegments: [...repoUri.pathSegments, 'issues', 'new'],
      queryParameters: {
        'template': '1_page_issue.yml',
        'page-url': '$siteUrl$pageUrl',
        'page-source': ?sourceUrl,
      },
    );

    return PageSourceInfo(
      issueUrl: issueUri.toString(),
      sourceUrl: sourceUrl,
    );
  }
}
