// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../../seo.dart';
import '../common/client/feedback.dart';

/// The trailing content of a documentation page, such as
/// feedback controls, last-updated information, and source links.
final class TrailingContent extends StatelessComponent {
  const TrailingContent({
    super.key,
    required this.productName,
    required this.versionKey,
    this.versionConfigPath = 'src/data/site.yml',
    this.versionExample = '3.47',
  });

  /// The product name displayed in the documentation version notice,
  /// such as `'Flutter'` or `'Dart'`.
  final String productName;

  /// The key in `page.data.site` holding the documented `major.minor` version.
  final String versionKey;

  /// Path mentioned in validation errors when [versionKey] is invalid.
  final String versionConfigPath;

  /// Example `major.minor` string shown in validation error messages.
  final String versionExample;

  @override
  Component build(BuildContext context) {
    final page = context.page;
    final pageData = page.data.page;
    final siteData = page.data.site;
    final pageDate = pageData['date'] as String?;

    final documentedVersion = _parseDocumentedVersion(siteData[versionKey]);

    final sourceInfo = page.sourceInfo;
    final issueUrl = sourceInfo.issueUrl;
    final pageSource = sourceInfo.sourceUrl;

    return div(
      id: 'trailing-content',
      attributes: {'data-nosnippet': 'true'},
      [
        FeedbackComponent(issueUrl: issueUrl),
        p(id: 'page-github-links', [
          span([
            .text(
              'Unless stated otherwise, the documentation on '
              'this site reflects $productName $documentedVersion. ',
            ),
            if (pageDate != null)
              .text(
                'Page last updated on $pageDate. ',
              ),
          ]),
          if (pageSource != null) ...[
            a(
              href: pageSource,
              attributes: const {'target': '_blank', 'rel': 'noopener'},
              const [.text('View source')],
            ),
            const span([.text(' or ')]),
          ],
          a(
            href: issueUrl,
            attributes: const {
              'title': 'Report an issue with this page',
              'target': '_blank',
              'rel': 'noopener',
            },
            [.text(pageSource == null ? 'Report an issue' : 'report an issue')],
          ),
          const .text('.'),
        ]),
      ],
    );
  }

  /// Returns [rawVersionValue] if it is a valid `major.minor` version string.
  String _parseDocumentedVersion(Object? rawVersionValue) {
    if (rawVersionValue is! String ||
        !_documentedVersionPattern.hasMatch(rawVersionValue)) {
      throw FormatException(
        '$versionKey in $versionConfigPath must be a '
        'quoted string in "major.minor" format, such as "$versionExample". '
        'Received: $rawVersionValue (${rawVersionValue.runtimeType}).',
      );
    }
    return rawVersionValue;
  }

  static final RegExp _documentedVersionPattern = RegExp(
    r'^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$',
  );
}
