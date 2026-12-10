// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../markdown.dart';

/// The information to display in the site banner,
/// as configured in `banner.yml` / `banner.yaml`.
///
/// The [text] is rendered as inline Markdown in [DashBanner], so it can
/// include links (such as `[label](url)`) and inline attributes
/// (such as `{:target="_blank"}` to open a link in a new tab).
///
/// Sites with a dedicated link-bar banner can also supply [mobileText] and
/// a banner-wide [link].
@immutable
final class BannerContent {
  /// Creates banner content with the specified [text] and optional
  /// [mobileText] and [link].
  const BannerContent({
    required this.text,
    this.mobileText,
    this.link,
  });

  /// Creates banner content from parsed YAML/JSON [bannerData].
  ///
  /// Throws a [FormatException] if `text` is missing or blank, or if
  /// `mobileText` / `link` are provided with non-string or blank values.
  factory BannerContent.fromMap(Map<Object?, Object?> bannerData) {
    final text = bannerData['text'];
    if (text is! String || text.trim().isEmpty) {
      throw FormatException('Invalid banner "text": $text');
    }

    final mobileText = bannerData['mobileText'];
    if (mobileText != null &&
        (mobileText is! String || mobileText.trim().isEmpty)) {
      throw FormatException('Invalid banner "mobileText": $mobileText');
    }

    final link = bannerData['link'];
    if (link != null && (link is! String || !_isValidLink(link))) {
      throw FormatException('Invalid banner "link": $link');
    }

    return BannerContent(
      text: text,
      mobileText: mobileText as String?,
      link: link as String?,
    );
  }

  static bool _isValidLink(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.startsWith('/')) {
      return !trimmed.startsWith('//');
    }
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        uri.isAbsolute &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  /// The banner copy, rendered as inline Markdown by [DashBanner].
  final String text;

  /// Optional concise banner copy for narrow viewports.
  final String? mobileText;

  /// Optional destination URL/path for banners that link as a whole.
  final String? link;
}

/// A site-wide banner rendered from inline-Markdown [BannerContent].
class DashBanner extends StatelessComponent {
  /// Creates a site banner that displays the specified [content].
  const DashBanner(this.content, {super.key});

  /// The content to render in this banner.
  final BannerContent content;

  @override
  Component build(BuildContext context) => div(
    id: 'site-banner',
    attributes: {'role': 'alert'},
    [
      p([DashMarkdown(content: content.text, inline: true)]),
    ],
  );
}
