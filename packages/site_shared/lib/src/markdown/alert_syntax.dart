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
  @override
  RegExp get pattern => RegExp(r'^:::([a-zA-Z-]+)(?:\s+(.*))?$');

  const AlertBlockSyntax();

  @override
  bool canParse(md.BlockParser parser) {
    return pattern.hasMatch(parser.current.content);
  }

  @override
  md.Node? parse(md.BlockParser parser) {
    final match = pattern.firstMatch(parser.current.content);
    if (match == null) return null;

    final alertType = _AlertType.fromTypeId(match.group(1)!.toLowerCase());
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

    final alertChildren = <md.Node>[];

    // If title is provided, create and add a header.
    if (title != null) {
      final headerChildren = <md.Node>[];

      // If the type has a corresponding icon, add it to the header.
      if (alertType.icon case final icon?) {
        final svgElement =
            md.Element('svg', [
                md.Element('path', [])..attributes['d'] = icon.path,
              ])
              ..attributes['viewBox'] = '0 -960 960 960'
              ..attributes['width'] = '1em'
              ..attributes['height'] = '1em'
              ..attributes['fill'] = 'currentColor'
              ..attributes['aria-hidden'] = 'true';
        final iconElement = md.Element('span', [svgElement])
          ..attributes['class'] = 'icon';

        // Unless the title starts with the name of the alert type,
        // the icon is the only non-color indication of the type.
        if (alertType.defaultTitle case final typeName?
            when !_startsWithPhrase(title, typeName)) {
          iconElement.attributes['role'] = 'img';
          iconElement.attributes['aria-label'] = typeName;
        } else {
          iconElement.attributes['aria-hidden'] = 'true';
        }
        headerChildren.add(iconElement);
      }

      // Parse the title as inline Markdown to support links, emphasis, etc.
      final titleNodes = parser.document.parseInline(title);
      headerChildren.add(md.Element('span', titleNodes));

      alertChildren.add(
        md.Element('div', headerChildren)..attributes['class'] = 'alert-header',
      );
    }

    final contentElement = md.Element('div', contentNodes)
      ..attributes['class'] = 'alert-content';
    alertChildren.add(contentElement);

    final alertElement = md.Element('aside', alertChildren)
      ..attributes['class'] = 'alert ${alertType.cssClass}';

    return alertElement;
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
    cssClass: 'alert-warning',
    icon: MaterialSymbols.construction,
    defaultTitle: 'Experimental',
  ),

  /// An alert for context or clarification.
  note(
    cssClass: 'alert-info',
    icon: MaterialSymbols.info,
    defaultTitle: 'Note',
  ),

  /// An alert for information that only applies to Flutter.
  flutterNote(
    cssClass: 'alert-info',
    icon: MaterialSymbols.flutter,
    defaultTitle: 'Flutter note',
  ),

  /// An alert for information about when a feature was added or changed.
  versionNote(
    cssClass: 'alert-info',
    icon: MaterialSymbols.merge_type,
    defaultTitle: 'Version note',
  ),

  /// An alert for an optional shortcut or technique.
  tip(
    cssClass: 'alert-success',
    icon: MaterialSymbols.lightbulb,
    defaultTitle: 'Tip',
  ),

  /// An alert for the preferred choice between valid approaches.
  recommend(
    cssClass: 'alert-success',
    icon: MaterialSymbols.bolt,
    defaultTitle: 'Recommended',
  ),

  /// An alert for a detail that readers need but might overlook.
  important(
    cssClass: 'alert-important',
    icon: MaterialSymbols.feedback,
    defaultTitle: 'Important',
  ),

  /// An alert for the risk of a serious or unrecoverable problem.
  warning(
    cssClass: 'alert-warning',
    icon: MaterialSymbols.warning,
    defaultTitle: 'Warning',
  ),

  /// An alert for the risk of a minor or recoverable problem.
  caution(
    cssClass: 'alert-error',
    icon: MaterialSymbols.error,
    defaultTitle: 'Caution',
  ),

  /// A neutral alert for related content, without an icon or default title.
  secondary(
    cssClass: 'alert-secondary',
  );

  /// The CSS class to add to `aside` element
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
    required this.cssClass,
    this.icon,
    this.defaultTitle,
  });

  /// Returns the [_AlertType] corresponding to the given [typeId].
  ///
  /// If the [typeId] does not match any known type,
  /// an [ArgumentError] is thrown.
  static _AlertType fromTypeId(String typeId) => switch (typeId) {
    'experimental' => _AlertType.experimental,
    'note' => _AlertType.note,
    'flutter-note' => _AlertType.flutterNote,
    'version-note' => _AlertType.versionNote,
    'tip' => _AlertType.tip,
    'recommend' => _AlertType.recommend,
    'important' => _AlertType.important,
    'warning' => _AlertType.warning,
    'caution' => _AlertType.caution,
    'secondary' => _AlertType.secondary,
    _ => throw ArgumentError('Unknown alert type: $typeId'),
  };
}
