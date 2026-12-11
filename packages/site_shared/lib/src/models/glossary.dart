// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:meta/meta.dart';

import '../../material_symbols.dart';
import '../../util.dart';

/// Different types of resources that glossary terms might link to.
enum ResourceType {
  term,
  article,
  tutorial,
  apiDoc,
  video,
  code,
  diagnostic,
  external;

  /// The Material Symbols icon associated with each resource type.
  IconData get icon => switch (this) {
    term => MaterialSymbols.dictionary_filled,
    tutorial => MaterialSymbols.school_filled,
    apiDoc => MaterialSymbols.description_filled,
    video => MaterialSymbols.play_arrow_filled,
    code => MaterialSymbols.code_blocks_filled,
    diagnostic => MaterialSymbols.lightbulb_filled,
    external => MaterialSymbols.open_in_new,
    _ => MaterialSymbols.article_filled,
  };

  /// Retrieve the most relevant [ResourceType] that
  /// corresponds to the [type] string.
  static ResourceType fromString(String? type) => switch (type?.toLowerCase()) {
    'term' || 'glossary' => ResourceType.term,
    'article' || 'doc' => ResourceType.article,
    'tutorial' => ResourceType.tutorial,
    'api' => ResourceType.apiDoc,
    'video' => ResourceType.video,
    'code' || 'sample' => ResourceType.code,
    'diagnostic' || 'lint' => ResourceType.diagnostic,
    'external' => ResourceType.external,
    _ => ResourceType.article,
  };
}

/// Represents a single glossary entry with all its metadata.
@immutable
final class GlossaryEntry {
  const GlossaryEntry({
    required this.term,
    required this.shortDescription,
    required this.id,
    this.longDescription,
    this.relatedLinks = const [],
    this.labels = const [],
    this.alternate = const [],
  });

  final String term;
  final String shortDescription;
  final String id;
  final String? longDescription;
  final List<RelatedLink> relatedLinks;
  final List<String> labels;
  final List<String> alternate;
}

/// Represents a related link for a glossary entry.
@immutable
final class RelatedLink {
  const RelatedLink({
    required this.text,
    required this.link,
    this.type = ResourceType.article,
  });

  final String text;
  final String link;
  final ResourceType type;
}

/// Represents a complete glossary with multiple entries.
@immutable
final class Glossary {
  const Glossary({required this.entries});

  /// The entries to include in the glossary. One for each term.
  final List<GlossaryEntry> entries;

  /// Create a [Glossary] from parsed data.
  ///
  /// Expects the format used by `glossary.yml`.
  ///
  /// Throws a [FormatException] if an entry's `short_description`
  /// contains a blank line, as it's rendered inline in
  /// glossary cards and tooltips and must be a single paragraph.
  factory Glossary.fromList(List<Object?> rawData) {
    final entries = <GlossaryEntry>[];

    for (final item in rawData) {
      if (item is Map<String, Object?>) {
        final term = item['term'] as String?;
        final shortDescription = item['short_description'] as String?;

        if (term != null && shortDescription != null) {
          if (_blankLinePattern.hasMatch(shortDescription)) {
            throw FormatException(
              'The "short_description" of the glossary entry for '
              '"$term" contains a blank line. '
              'Short descriptions must be a single paragraph. '
              'Move any additional paragraphs to "long_description".',
            );
          }

          final relatedLinks = <RelatedLink>[];
          final rawLinks = item['related_links'] as List<Object?>?;

          if (rawLinks != null) {
            for (final link in rawLinks) {
              if (link is Map<String, Object?>) {
                relatedLinks.add(
                  RelatedLink(
                    text: link['text'] as String,
                    link: link['link'] as String,
                    type: ResourceType.fromString(link['type'] as String?),
                  ),
                );
              }
            }
          }

          entries.add(
            GlossaryEntry(
              term: term,
              shortDescription: shortDescription,
              id: item['id'] as String? ?? slugify(term),
              longDescription: item['long_description'] as String?,
              relatedLinks: relatedLinks,
              labels:
                  (item['labels'] as List<Object?>?)?.cast<String>() ??
                  const [],
              alternate:
                  (item['alternate'] as List<Object?>?)?.cast<String>() ??
                  const [],
            ),
          );
        }
      }
    }

    // Sort entries alphabetically by term.
    entries.sort(
      (a, b) => a.term.toLowerCase().compareTo(b.term.toLowerCase()),
    );

    return Glossary(entries: entries);
  }
}

/// Matches a blank line, which separates Markdown paragraphs.
final RegExp _blankLinePattern = RegExp(r'\n[ \t]*\n');
