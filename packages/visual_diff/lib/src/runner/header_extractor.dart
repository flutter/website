// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import '../models/header_metadata.dart';

final RegExp _entityPattern = RegExp(
  '&(?:#([0-9]+)|#x([0-9a-f]+)|(amp|lt|gt|quot|apos|nbsp));',
  caseSensitive: false,
);

/// Decodes common HTML entities into plain text.
String _unescapeHtml(String input) {
  // Decode in one pass so escaped entities, such as `&amp;lt;`, stay escaped.
  return input.replaceAllMapped(_entityPattern, (match) {
    final codePoint =
        int.tryParse(match[1] ?? '') ?? int.tryParse(match[2] ?? '', radix: 16);
    if (codePoint != null && codePoint <= 0x10FFFF) {
      return String.fromCharCode(codePoint);
    }
    return switch (match[3]?.toLowerCase()) {
      'amp' => '&',
      'lt' => '<',
      'gt' => '>',
      'quot' => '"',
      'apos' => "'",
      'nbsp' => ' ',
      _ => match[0]!,
    };
  });
}

/// Extracts the page metadata from [html].
HeaderMetadata extractHeaderMetadataFromHtml(String html) {
  final titleRegex = RegExp(
    r'<title[^>]*>(.*?)</title>',
    caseSensitive: false,
    dotAll: true,
  );
  final titleMatch = titleRegex.firstMatch(html);
  final rawTitle = titleMatch?[1]?.trim() ?? '';
  final title = _unescapeHtml(rawTitle);

  String? canonical;
  final linkTagRegex = RegExp(
    r'''<link\b((?:[^>"']|"[^"]*"|'[^']*')+)>''',
    caseSensitive: false,
    dotAll: true,
  );
  final relCanonicalRegex = RegExp(
    r'''\brel=\s*(?:"canonical"|'canonical')''',
    caseSensitive: false,
    dotAll: true,
  );
  final hrefRegex = RegExp(
    r'''\bhref=\s*(?:"([^"]*)"|'([^']*)')''',
    caseSensitive: false,
    dotAll: true,
  );

  for (final match in linkTagRegex.allMatches(html)) {
    final attributes = match[1] ?? '';
    if (relCanonicalRegex.hasMatch(attributes)) {
      final hrefMatch = hrefRegex.firstMatch(attributes);
      if (hrefMatch != null) {
        final href = hrefMatch[1] ?? hrefMatch[2] ?? '';
        canonical = _unescapeHtml(href.trim());
        break;
      }
    }
  }

  final meta = <String, String>{};
  final metaTagRegex = RegExp(
    r'''<meta\b((?:[^>"']|"[^"]*"|'[^']*')+)>''',
    caseSensitive: false,
    dotAll: true,
  );
  final nameAttrRegex = RegExp(
    r'''\b(name|property|http-equiv)=\s*(?:"([^"]*)"|'([^']*)')''',
    caseSensitive: false,
    dotAll: true,
  );
  final contentAttrRegex = RegExp(
    r'''\bcontent=\s*(?:"([^"]*)"|'([^']*)')''',
    caseSensitive: false,
    dotAll: true,
  );

  for (final match in metaTagRegex.allMatches(html)) {
    final attributes = match[1] ?? '';
    final nameMatch = nameAttrRegex.firstMatch(attributes);
    final contentMatch = contentAttrRegex.firstMatch(attributes);

    if (nameMatch != null && contentMatch != null) {
      final name = (nameMatch[2] ?? nameMatch[3] ?? '').trim();
      final rawContent = contentMatch[1] ?? contentMatch[2] ?? '';
      final content = _unescapeHtml(rawContent.trim());
      meta[name] = content;
    }
  }

  return HeaderMetadata(
    title: title,
    canonical: canonical,
    meta: meta,
  );
}

/// Extracts the page metadata from the HTML in [file].
///
/// Returns empty metadata if [file] doesn't exist.
Future<HeaderMetadata> extractHeaderMetadataFromFile(File file) async {
  if (!file.existsSync()) {
    return const HeaderMetadata();
  }
  final content = await file.readAsString();
  return extractHeaderMetadataFromHtml(content);
}

/// JavaScript that reads page metadata from the browser DOM.
const String puppeteerHeaderExtractionScript = r'''() => {
  const meta = {};
  for (const el of document.querySelectorAll('meta')) {
    const key = el.getAttribute('name') || el.getAttribute('property') || el.getAttribute('http-equiv');
    const content = el.getAttribute('content');
    if (key && content !== null) {
      meta[key] = content;
    }
  }
  const canonicalEl = document.querySelector('link[rel="canonical"]');
  const canonical = canonicalEl ? canonicalEl.getAttribute('href') : null;
  return {
    'title': document.title || '',
    'canonical': canonical,
    'meta': meta,
  };
}''';
