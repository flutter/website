// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:markdown/markdown.dart' as md;

import '../../material_symbols.dart';

/// A Markdown block syntax for asides, also known as alerts or callouts.
///
/// An aside starts with `:::`, its type, and
/// an optional title that can include inline Markdown.
/// It ends with `:::` on a line of its own:
///
/// ```markdown
/// :::important Commit your app's lockfile
/// The `pubspec.lock` file keeps everyone on
/// the **same dependency versions**.
/// :::
/// ```
///
/// This example renders as HTML similar to the following:
///
/// ```html
/// <aside class="aside aside-important">
///   <div class="aside-header">
///     <span class="icon" role="img" aria-label="Important">
///       <svg>...</svg>
///     </span>
///     <span>Commit your app's lockfile</span>
///   </div>
///   <div class="aside-content">
///     <p>
///       The <code>pubspec.lock</code> file keeps everyone on
///       the <strong>same dependency versions</strong>.
///     </p>
///   </div>
/// </aside>
/// ```
///
/// Asides without a title use the default title for their type, if it has one.
///
/// The icon is labeled with the name of the type for assistive technologies,
/// unless the title already starts with that name.
///
/// Parsing throws an [ArgumentError] if the type isn't supported or
/// a [FormatException] if the aside isn't closed or contains another aside.
///
/// To learn how to use asides in Markdown and which types are available,
/// check out the [aside contributor docs][].
///
/// [aside contributor docs]: https://docs.flutter.dev/contribute/docs/asides
final class AsideBlockSyntax extends md.BlockSyntax {
  /// Creates a block syntax that parses asides.
  const AsideBlockSyntax();

  /// Matches the opening line of an aside,
  /// capturing its type and optional title.
  static final RegExp _openingPattern = RegExp(
    r'^:::([a-zA-Z-]+)(?:\s+(.*))?$',
  );

  @override
  RegExp get pattern => _openingPattern;

  @override
  md.Node? parse(md.BlockParser parser) {
    final match = pattern.firstMatch(parser.current.content);
    if (match == null) return null;

    final asideType = _AsideType.fromId(match.group(1)!.toLowerCase());
    final customTitle = match.group(2)?.trim() ?? '';
    final title = customTitle.isEmpty ? asideType.defaultTitle : customTitle;

    // Advance past the opening line.
    final openingLine = parser.current.content;
    parser.advance();

    // Collect content lines until we find the closing `:::`.
    final contentLines = <String>[];
    while (true) {
      if (parser.isDone) {
        throw FormatException(
          'Aside is missing a closing `:::` line',
          openingLine,
        );
      }

      final line = parser.current.content;
      if (pattern.hasMatch(line.trimLeft())) {
        throw FormatException(
          "Asides can't be nested, so close this aside with `:::` "
          'before starting `${line.trim()}`',
          openingLine,
        );
      }

      parser.advance();
      if (line.trim() == ':::') break;
      contentLines.add(line);
    }

    // Create a new BlockParser with the same document context.
    // This preserves link references and other document-level state.
    final contentNodes = md.BlockParser(
      contentLines.map(md.Line.new).toList(growable: false),
      parser.document,
    ).parseLines(parentSyntax: this);

    return md.Element('aside', [
      if (title != null) _buildHeader(asideType, title),
      md.Element('div', contentNodes)..attributes['class'] = 'aside-content',
    ])..attributes['class'] = 'aside ${asideType.cssClass}';
  }

  /// Builds the aside header with the [title] and the [type]'s icon, if any.
  static md.Element _buildHeader(_AsideType type, String title) {
    // Unless the title starts with the name of the aside type,
    // the icon is the only non-color indication of the type.
    final typeName = type.defaultTitle;
    final iconLabel = typeName != null && !_startsWithPhrase(title, typeName)
        ? typeName
        : null;

    return md.Element('div', [
      if (type.icon case final icon?) _buildIcon(icon, label: iconLabel),
      // Leave the inline Markdown for the document to parse later,
      // once it knows about any link references defined after the aside.
      md.Element('span', [md.UnparsedContent(title)]),
    ])..attributes['class'] = 'aside-header';
  }

  /// Builds an element that displays the [icon].
  ///
  /// The [label] is the icon's accessible name.
  /// If it's `null`, the icon is hidden from assistive technologies.
  static md.Element _buildIcon(IconData icon, {required String? label}) {
    final svg =
        md.Element('svg', [
            md.Element('path', [])..attributes['d'] = icon.path,
          ])
          ..attributes['viewBox'] = '0 -960 960 960'
          ..attributes['width'] = '1em'
          ..attributes['height'] = '1em'
          ..attributes['fill'] = 'currentColor'
          ..attributes['aria-hidden'] = 'true';

    return md.Element('span', [svg])
      ..attributes.addAll({
        'class': 'icon',
        if (label != null) ...{
          'role': 'img',
          'aria-label': label,
        } else
          'aria-hidden': 'true',
      });
  }

  /// Whether [text] starts with [phrase] as whole words, ignoring case.
  static bool _startsWithPhrase(String text, String phrase) => RegExp(
    '^${RegExp.escape(phrase)}\\b',
    caseSensitive: false,
  ).hasMatch(text);
}

/// A type of aside supported by [AsideBlockSyntax].
///
/// Each type determines the aside's style, icon, and default title.
enum _AsideType {
  /// An aside for a feature that's still in development and might change.
  experimental(
    id: 'experimental',
    cssClass: 'aside-warning',
    icon: MaterialSymbols.science,
    defaultTitle: 'Experimental',
  ),

  /// An aside for context or clarification.
  note(
    id: 'note',
    cssClass: 'aside-info',
    icon: MaterialSymbols.info,
    defaultTitle: 'Note',
  ),

  /// An aside for information that only applies to Flutter.
  flutterNote(
    id: 'flutter-note',
    cssClass: 'aside-info',
    icon: MaterialSymbols.flutter,
    defaultTitle: 'Flutter note',
  ),

  /// An aside for information about when a feature was added or changed.
  versionNote(
    id: 'version-note',
    cssClass: 'aside-info',
    icon: MaterialSymbols.history,
    defaultTitle: 'Version note',
  ),

  /// An aside for an optional shortcut or technique.
  tip(
    id: 'tip',
    cssClass: 'aside-success',
    icon: MaterialSymbols.lightbulb,
    defaultTitle: 'Tip',
  ),

  /// An aside for the preferred choice between valid approaches.
  recommend(
    id: 'recommend',
    cssClass: 'aside-success',
    icon: MaterialSymbols.thumb_up,
    defaultTitle: 'Recommended',
  ),

  /// An aside for a detail that readers need but might overlook.
  important(
    id: 'important',
    cssClass: 'aside-important',
    icon: MaterialSymbols.feedback,
    defaultTitle: 'Important',
  ),

  /// An aside for a situation where readers should proceed carefully.
  caution(
    id: 'caution',
    cssClass: 'aside-warning',
    icon: MaterialSymbols.warning,
    defaultTitle: 'Caution',
  ),

  /// An aside for a risk to readers' work, money, security, or users.
  ///
  /// Styled as more severe than [caution].
  warning(
    id: 'warning',
    cssClass: 'aside-error',
    icon: MaterialSymbols.report,
    defaultTitle: 'Warning',
  ),

  /// A neutral aside for related content, without an icon or default title.
  secondary(
    id: 'secondary',
    cssClass: 'aside-secondary',
  );

  /// The ID used for this type in Markdown, such as `flutter-note`.
  final String id;

  /// The CSS class added to the `<aside>` element to style this type.
  final String cssClass;

  /// The Material Symbols icon displayed in the aside header.
  ///
  /// If `null`, the header doesn't include an icon.
  final IconData? icon;

  /// The title displayed in the aside header if the Markdown doesn't set one.
  ///
  /// If `null`, an aside without a custom title doesn't have a header.
  ///
  /// Also used as the icon's accessible name,
  /// unless a custom title already starts with it.
  final String? defaultTitle;

  /// Creates an aside type identified by [id] and styled with [cssClass].
  const _AsideType({
    required this.id,
    required this.cssClass,
    this.icon,
    this.defaultTitle,
  });

  /// All aside types, keyed by [id].
  static final Map<String, _AsideType> _byId = {
    for (final type in values) type.id: type,
  };

  /// Returns the aside type with the given [id].
  ///
  /// Throws an [ArgumentError] if no type has that ID.
  static _AsideType fromId(String id) =>
      _byId[id] ?? (throw ArgumentError('Unknown aside type: $id'));
}
