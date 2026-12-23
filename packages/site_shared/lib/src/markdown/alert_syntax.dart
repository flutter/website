// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:markdown/markdown.dart' as md;

import '../../material_symbols.dart';

/// A custom Markdown block syntax for alerts that are
/// opened and closed with `:::`.
///
/// Example:
///
/// ```md
/// :::important The title of my alert
/// The content of my alert.
/// :::
/// ```
///
/// This renders as HTML similar to:
/// ```html
/// <aside class="alert alert-important">
///   <div class="alert-header">
///     <span class="icon" role="img" aria-label="Important">important_icon</span>
///     <span>The title of my alert</span>
///   </div>
///   <div class="alert-content">
///     <p>The content of my alert.</p>
///   </div>
/// </aside>
/// ```
///
/// If no title is provided, the title defaults to the name of the alert type.
/// If the title starts with the name of the alert type,
/// the icon is hidden from assistive technologies as it's redundant.
final class AlertBlockSyntax extends md.BlockSyntax {
  const AlertBlockSyntax();

  static final RegExp _openingPattern = RegExp(
    r'^:::([a-zA-Z-]+)(?:\s+(.*))?$',
  );

  @override
  RegExp get pattern => _openingPattern;

  @override
  md.Node? parse(md.BlockParser parser) {
    final match = pattern.firstMatch(parser.current.content);
    if (match == null) return null;

    final alertType = _AlertType.fromId(match.group(1)!.toLowerCase());
    final customTitle = match.group(2)?.trim() ?? '';
    final title = customTitle.isEmpty ? alertType.defaultTitle : customTitle;

    // Advance past the opening line.
    parser.advance();

    // Collect content lines until we find the closing :::.
    final contentLines = <String>[];
    while (!parser.isDone) {
      final line = parser.current.content;
      if (line.trim() == ':::') {
        // Consume the closing line.
        parser.advance();
        break;
      }
      contentLines.add(line);
      parser.advance();
    }

    // Create a new BlockParser with the same document context.
    // This preserves link references and other document-level state.
    final contentNodes = md.BlockParser(
      contentLines.map(md.Line.new).toList(growable: false),
      parser.document,
    ).parseLines(parentSyntax: this);

    return md.Element('aside', [
      if (title != null) _buildHeader(alertType, title),
      md.Element('div', contentNodes)..attributes['class'] = 'alert-content',
    ])..attributes['class'] = 'alert ${alertType.cssClass}';
  }

  /// Builds the header with the [title] and the icon for the [type], if any.
  static md.Element _buildHeader(_AlertType type, String title) {
    // Unless the title starts with the name of the alert type,
    // the icon is the only non-color indication of the type.
    final typeName = type.defaultTitle;
    final iconLabel = typeName != null && !_startsWithPhrase(title, typeName)
        ? typeName
        : null;

    return md.Element('div', [
      if (type.icon case final icon?) _buildIcon(icon, label: iconLabel),
      // Leave the inline Markdown for the document to parse later,
      // once it knows about any link references defined after the alert.
      md.Element('span', [md.UnparsedContent(title)]),
    ])..attributes['class'] = 'alert-header';
  }

  /// Builds the [icon] with the [label] as its accessible name, or
  /// hidden from assistive technologies if the [label] is `null`.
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

/// The supported types of alerts, otherwise known as asides or callouts.
enum _AlertType {
  /// An alert for a feature that's still in development and might change.
  experimental(
    id: 'experimental',
    cssClass: 'alert-warning',
    icon: MaterialSymbols.science,
    defaultTitle: 'Experimental',
  ),

  /// An alert for context or clarification.
  note(
    id: 'note',
    cssClass: 'alert-info',
    icon: MaterialSymbols.info,
    defaultTitle: 'Note',
  ),

  /// An alert for information that only applies to Flutter.
  flutterNote(
    id: 'flutter-note',
    cssClass: 'alert-info',
    icon: MaterialSymbols.flutter,
    defaultTitle: 'Flutter note',
  ),

  /// An alert for information about when a feature was added or changed.
  versionNote(
    id: 'version-note',
    cssClass: 'alert-info',
    icon: MaterialSymbols.history,
    defaultTitle: 'Version note',
  ),

  /// An alert for an optional shortcut or technique.
  tip(
    id: 'tip',
    cssClass: 'alert-success',
    icon: MaterialSymbols.lightbulb,
    defaultTitle: 'Tip',
  ),

  /// An alert for the preferred choice between valid approaches.
  recommend(
    id: 'recommend',
    cssClass: 'alert-success',
    icon: MaterialSymbols.thumb_up,
    defaultTitle: 'Recommended',
  ),

  /// An alert for a detail that readers need but might overlook.
  important(
    id: 'important',
    cssClass: 'alert-important',
    icon: MaterialSymbols.feedback,
    defaultTitle: 'Important',
  ),

  /// An alert for the risk of a serious or unrecoverable problem.
  warning(
    id: 'warning',
    cssClass: 'alert-warning',
    icon: MaterialSymbols.warning,
    defaultTitle: 'Warning',
  ),

  /// An alert for the risk of a minor or recoverable problem.
  caution(
    id: 'caution',
    cssClass: 'alert-error',
    icon: MaterialSymbols.report,
    defaultTitle: 'Caution',
  ),

  /// A neutral alert for related content, without an icon or default title.
  secondary(
    id: 'secondary',
    cssClass: 'alert-secondary',
  );

  /// The ID that follows the opening `:::` in the Markdown.
  final String id;

  /// The CSS class to add to the `aside` element.
  final String cssClass;

  /// The Material Symbols icon to display in the alert header.
  ///
  /// If `null`, no icon is displayed.
  final IconData? icon;

  /// The default title to display in the alert header if
  /// no title is explicitly provided in the Markdown.
  ///
  /// If `null`, no title will be displayed if one wasn't explicitly provided.
  ///
  /// Also used as the icon's accessible name if
  /// a custom title doesn't already start with it.
  final String? defaultTitle;

  const _AlertType({
    required this.id,
    required this.cssClass,
    this.icon,
    this.defaultTitle,
  });

  static final Map<String, _AlertType> _byId = {
    for (final type in values) type.id: type,
  };

  /// Returns the [_AlertType] with the given [id].
  ///
  /// If the [id] does not match any known type,
  /// an [ArgumentError] is thrown.
  static _AlertType fromId(String id) =>
      _byId[id] ?? (throw ArgumentError('Unknown alert type: $id'));
}
