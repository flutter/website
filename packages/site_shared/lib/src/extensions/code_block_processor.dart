// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert' show LineSplitter;

import 'package:collection/collection.dart';
import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' as jaspr;
import 'package:jaspr_content/jaspr_content.dart';
import 'package:meta/meta.dart';
import 'package:number_ranges/number_ranges.dart';
import 'package:opal/opal.dart' as opal;

import '../../components/common/wrapped_code_block.dart';
import '../../components/dartpad/dartpad_injector.dart';
import '../dartpad/project.dart';
import '../highlight/theme/dark.dart';
import '../highlight/theme/light.dart';
import '../highlight/token_renderer.dart' as highlighter;

final class CodeBlockProcessor implements PageExtension {
  static final opal.LanguageRegistry _languageRegistry =
      opal.LanguageRegistry.withDefaults();

  const CodeBlockProcessor({required this.defaultTitle});

  final String defaultTitle;

  @override
  Future<List<Node>> apply(Page page, List<Node> nodes) async {
    return _processNodes(nodes, DartPadProjects(page.path));
  }

  /// Processes [nodes] in document order.
  List<Node> _processNodes(List<Node> nodes, DartPadProjects projects) {
    return [for (final node in nodes) _processNode(node, projects)];
  }

  /// Replaces a `pre` containing `code` or visits the children of [node].
  Node _processNode(Node node, DartPadProjects projects) {
    if (node is! ElementNode) return node;

    if (node.tag.toLowerCase() == 'pre') {
      final children = node.children;
      if (children != null && children.isNotEmpty) {
        final firstChild = children.first;
        if (firstChild is ElementNode && firstChild.tag == 'code') {
          final language = _extractLanguage(
            firstChild.attributes['class'] ?? '',
          );

          final rawMetadata = firstChild.attributes.remove('data-meta');
          final metadata = rawMetadata != null
              ? _parseAttributes(rawMetadata)
              : const <String, String?>{};
          final title = metadata['title'];

          if (language == 'dartpad') {
            final height = _parseDartPadHeight(metadata);
            final theme = _parseDartPadTheme(metadata);
            final source = firstChild.innerText;
            final (:archive, :file) = projects.build(
              source,
              dependencies: metadata['dependencies'],
            );
            return ComponentNode(
              DartPadInjector(
                archive: archive,
                file: file,
                source: dom.code([.text(source)]),
                title: title ?? defaultTitle,
                height: height,
                theme: theme,
              ),
            );
          }

          final lines = _extractContent(firstChild);
          final tag = metadata['tag'];

          final skipHighlighting = metadata.containsKey('noHighlight');

          var showLineNumbers = false;
          int? initialLineNumber;
          if (metadata.containsKey('showLineNumbers')) {
            showLineNumbers = true;

            final rawShowLineNumbers = metadata['showLineNumbers'];
            if (rawShowLineNumbers != null) {
              initialLineNumber = int.tryParse(rawShowLineNumbers);
            } else {
              initialLineNumber = 1;
            }
          }

          final isDiff = metadata.containsKey('diff');
          if (isDiff && showLineNumbers) {
            throw ArgumentError(
              'showLineNumbers and diff are not supported on the same '
              'code block yet.',
            );
          }

          final isCollapsed = metadata.containsKey('collapsed');
          if (isCollapsed && title == null) {
            throw ArgumentError('Collapsed code blocks must have a title.');
          }

          final isFolding = metadata.containsKey('foldable');

          final diffResult = isDiff
              ? _processDiffLines(lines, isFolding: isFolding)
              : (
                  lines: lines,
                  addedLines: const NumberRanges.empty(),
                  removedLines: const NumberRanges.empty(),
                );
          final foldingResult = isFolding
              ? _processFoldingLines(diffResult.lines)
              : (lines: diffResult.lines, foldingRanges: <FoldingRange>[]);

          final codeLines = _removeHighlights(
            foldingResult.lines,
            skipHighlighting,
          );
          final highlightLines = _parseHighlightLines(
            metadata,
            codeLines.length,
          );
          final processedContent = highlightCode(
            codeLines,
            language: language,
            skipSyntaxHighlighting: skipHighlighting,
          );

          return ComponentNode(
            WrappedCodeBlock(
              content: processedContent,
              language: language,
              languagesToHide: const {
                'plaintext',
                'text',
                'console',
                'ps',
                'diff',
              },
              title: title,
              highlightLines: highlightLines,
              addedLines: diffResult.addedLines,
              removedLines: diffResult.removedLines,
              foldingRanges: foldingResult.foldingRanges,
              tag: tag != null ? CodeBlockTag.parse(tag) : null,
              initialLineNumber: initialLineNumber ?? 1,
              showLineNumbers: showLineNumbers,
              collapsed: isCollapsed,
            ),
          );
        }
      }
    }

    final nodeChildren = node.children;
    return ElementNode(
      node.tag,
      node.attributes,
      nodeChildren != null ? _processNodes(nodeChildren, projects) : null,
    );
  }

  static List<List<jaspr.Component>> highlightCode(
    List<CodeLine> codeLines, {
    required String language,
    bool skipSyntaxHighlighting = false,
  }) {
    final content = codeLines.map((line) => line.content).toList();
    final languageHighlighter = switch (_languageRegistry[language]) {
      final highlighter? when !skipSyntaxHighlighting => highlighter,
      _ => opal.BuiltInLanguages.text,
    };
    final highlightedSpans = languageHighlighter.tokenize(content);
    var renderedSpans = highlighter.ThemedSpanRenderer(
      themeByName: {
        'light': highlighter.SyntaxHighlightingTheme(dashLightTheme),
        'dark': highlighter.SyntaxHighlightingTheme(dashDarkTheme),
      },
    ).render(highlightedSpans);

    if (language == 'console') {
      renderedSpans = _applyConsoleStyles(renderedSpans);
    }

    return [
      for (var i = 0; i < renderedSpans.length; i++)
        _processLine(renderedSpans[i], codeLines[i].highlights),
    ];
  }

  static const _consolePromptTokenTag = '__console_prompt_token';

  static List<List<highlighter.ThemedSpan>> _applyConsoleStyles(
    List<List<highlighter.ThemedSpan>> lines,
  ) {
    return [
      for (final line in lines)
        if (line
            case [
              final span,
              ...final rest,
            ]
            when span.content.startsWith('\$ '))
          [
            highlighter.ThemedSpan(
              content: '\$ ',
              styleByTheme: {
                'light': dashLightTheme[opal.Tags.comment]!,
                'dark': dashDarkTheme[opal.Tags.comment]!,
              },
              tag: _consolePromptTokenTag,
            ),
            if (span.content.length > 2)
              highlighter.ThemedSpan(
                content: span.content.substring(2),
                styleByTheme: span.styleByTheme,
                tag: span.tag,
              ),
            ...rest,
          ]
        else
          line,
    ];
  }

  static List<jaspr.Component> _processLine(
    List<highlighter.ThemedSpan> spans,
    List<({int startColumn, int length})> highlights,
  ) {
    if (highlights.isEmpty) {
      return spans.map(_createSpan).toList(growable: false);
    }

    final processedSpans = <jaspr.Component>[];
    var currentColumn = 0;

    for (final span in spans) {
      final spanEnd = currentColumn + span.content.length;
      final intersecting = _findIntersectingHighlights(
        highlights,
        currentColumn,
        spanEnd,
      );

      if (intersecting.isEmpty) {
        processedSpans.add(_createSpan(span));
      } else {
        processedSpans.addAll(
          _splitSpanByHighlights(span, intersecting, currentColumn),
        );
      }
      currentColumn = spanEnd;
    }

    return processedSpans;
  }

  static List<({int startColumn, int length})> _findIntersectingHighlights(
    List<({int startColumn, int length})> highlights,
    int spanStart,
    int spanEnd,
  ) => highlights
      .where((h) {
        final highlightEnd = h.startColumn + h.length;
        return !(spanStart >= highlightEnd || spanEnd <= h.startColumn);
      })
      .sorted((a, b) => a.startColumn.compareTo(b.startColumn));

  static List<jaspr.Component> _splitSpanByHighlights(
    highlighter.ThemedSpan span,
    List<({int startColumn, int length})> highlights,
    int spanStart,
  ) {
    final result = <jaspr.Component>[];
    final spanLength = span.content.length;
    var processedStart = 0;

    for (final highlight in highlights) {
      final highlightEnd = highlight.startColumn + highlight.length;
      final startInSpan = (highlight.startColumn - spanStart).clamp(
        0,
        spanLength,
      );
      final endInSpan = (highlightEnd - spanStart).clamp(0, spanLength);

      // Add non-highlighted portion before the highlight.
      if (processedStart < startInSpan) {
        result.add(
          _createSpan(
            span,
            content: span.content.substring(processedStart, startInSpan),
          ),
        );
      }

      // Add highlighted portion.
      if (startInSpan < endInSpan) {
        result.add(
          jaspr.Component.element(
            tag: 'mark',
            attributes: const {'class': 'highlight'},
            children: [
              _createSpan(
                span,
                content: span.content.substring(startInSpan, endInSpan),
              ),
            ],
          ),
        );
        processedStart = endInSpan;
      }
    }

    // Add remaining non-highlighted portion.
    if (processedStart < spanLength) {
      result.add(
        _createSpan(
          span,
          content: span.content.substring(processedStart),
        ),
      );
    }

    return result;
  }

  static jaspr.Component _createSpan(
    highlighter.ThemedSpan span, {
    String? content,
  }) {
    return dom.span(
      [.text(content ?? span.content)],
      attributes: {
        'style': ?span.toInlineStyle(defaultTheme: 'light'),
        if (span.tag == _consolePromptTokenTag) 'aria-hidden': 'true',
      },
    );
  }

  String _extractLanguage(String className) {
    final match = RegExp(r'language-(\w+)').firstMatch(className);
    return match?.group(1)?.toLowerCase() ?? 'plaintext';
  }

  List<String> _extractContent(Node node) {
    // Remove trailing empty spaces and new lines.
    final text = node.innerText.trimRight();

    return const LineSplitter()
        .convert(text)
        .map((l) => l.trimRight())
        .toList(growable: false);
  }

  List<CodeLine> _removeHighlights(
    List<String> lines, [
    bool skipHighlighting = false,
  ]) {
    if (skipHighlighting) {
      return lines
          .map((line) => CodeLine(content: line, highlights: const []))
          .toList(growable: false);
    }

    final lineHighlights = <int, List<({int startColumn, int length})>>{};
    ({int startLine, int startColumn})? currentHighlight;

    final processedLines = <String>[];

    for (var lineIndex = 0; lineIndex < lines.length; lineIndex++) {
      final line = lines[lineIndex];
      if (line.trim().isEmpty) {
        // Empty lines should still be a part of the output.
        processedLines.add('');
        continue;
      }

      final processedLine = StringBuffer();
      var i = 0;

      while (i < line.length) {
        // Check for the opening marker [!.
        if (i + 1 < line.length && line[i] == '[' && line[i + 1] == '!') {
          if (currentHighlight != null) {
            throw ArgumentError(
              'Opening highlight marker "[!" found at '
              'line ${lineIndex + 1}, column ${i + 1} while '
              'previous highlight at line ${currentHighlight.startLine + 1}, '
              'column ${currentHighlight.startColumn + 1} is not closed',
            );
          }
          currentHighlight = (
            startLine: lineIndex,
            startColumn: processedLine.length,
          );

          // Skip past the [! marker in the line.
          i += 2;
          continue;
        }

        // If there's an open highlight span, check for the closing marker !].
        if (currentHighlight != null &&
            i + 1 < line.length &&
            line[i] == '!' &&
            line[i + 1] == ']') {
          if (currentHighlight.startLine == lineIndex) {
            // If the highlight span is opened and closed in the same line.
            lineHighlights.putIfAbsent(lineIndex, () => []).add((
              startColumn: currentHighlight.startColumn,
              length: processedLine.length - currentHighlight.startColumn,
            ));
          } else {
            // If the highlight span is opened then closed in separate lines.

            // Add the highlight range for the line the span is opened in.
            lineHighlights
                .putIfAbsent(currentHighlight.startLine, () => [])
                .add((
                  startColumn: currentHighlight.startColumn,
                  length:
                      processedLines[currentHighlight.startLine].length -
                      currentHighlight.startColumn,
                ));

            // Add the highlight range for the lines completely included.
            for (var j = currentHighlight.startLine + 1; j < lineIndex; j++) {
              lineHighlights.putIfAbsent(j, () => []).add((
                startColumn: 0,
                length: processedLines[j].length,
              ));
            }

            // Add the highlight range for the line the span is closed in.
            lineHighlights.putIfAbsent(lineIndex, () => []).add((
              startColumn: 0,
              length: processedLine.length,
            ));
          }

          currentHighlight = null;

          // Skip past the !] marker in the line.
          i += 2;
          continue;
        }

        processedLine.write(line[i]);
        i++;
      }

      processedLines.add(processedLine.toString());
    }

    // Check if a highlight span was never closed.
    if (currentHighlight != null) {
      throw ArgumentError(
        'Unclosed highlight marker starting at '
        'line ${currentHighlight.startLine + 1}, '
        'column ${currentHighlight.startColumn + 1}',
      );
    }

    return [
      for (var i = 0; i < processedLines.length; i++)
        CodeLine(
          content: processedLines[i],
          highlights: lineHighlights[i] ?? [],
        ),
    ];
  }

  /// Processes lines for diff mode, extracting added/removed line markers.
  ///
  /// Lines starting with '+' are marked as added lines.
  /// Lines starting with '-' are marked as removed lines.
  /// The first two characters (marker and space) are removed from each line.
  ///
  /// If [isFolding] is true, folding markers aren't counted as lines,
  /// since [_processFoldingLines] later removes them.
  ({
    List<String> lines,
    NumberRanges addedLines,
    NumberRanges removedLines,
  })
  _processDiffLines(List<String> lines, {required bool isFolding}) {
    final addedLines = <int>[];
    final removedLines = <int>[];
    final processedLines = <String>[];
    var lineNumber = 0;

    for (final line in lines) {
      // Remove the first 2 characters (marker and space).
      final processedLine = line.length >= 2 ? line.substring(2) : '';
      processedLines.add(processedLine);

      if (isFolding && _foldingMarkers.contains(processedLine.trim())) {
        continue;
      }

      lineNumber += 1;
      switch (line.isNotEmpty ? line[0] : '') {
        case '+':
          addedLines.add(lineNumber);
        case '-':
          removedLines.add(lineNumber);
      }
    }

    return (
      lines: processedLines,
      addedLines: .fromValues(addedLines),
      removedLines: .fromValues(removedLines),
    );
  }

  /// The lines that start or end a folding range, ignoring outer whitespace.
  static const Set<String> _foldingMarkers = {'[*', '[* -', '*]'};

  /// Processes lines for folding mode, extracting folding range line markers.
  ///
  /// Lines equal to '[*' are marked as the start of an open folding range.
  /// Lines equal to '[* -' are marked as the start of a closed folding range.
  /// Lines equal to '*]' are marked as the end of a folding range.
  /// The folding markers are removed from the lines.
  ({
    List<String> lines,
    List<FoldingRange> foldingRanges,
  })
  _processFoldingLines(List<String> lines) {
    final foldingRanges = <FoldingRange>[];
    final processedLines = <String>[];
    final foldingStack = <({int start, bool open})>[];

    for (var lineIndex = 0; lineIndex < lines.length; lineIndex += 1) {
      final line = lines[lineIndex];
      final trimmedLine = line.trim();

      if (!_foldingMarkers.contains(trimmedLine)) {
        processedLines.add(line);
        continue;
      }

      // To account for removal of the folding marker lines.
      final lineIndexCorrection =
          (foldingRanges.length * 2) + foldingStack.length;

      if (trimmedLine != '*]') {
        foldingStack.add((
          start: lineIndex + 1 - lineIndexCorrection,
          open: trimmedLine == '[*',
        ));
      } else if (foldingStack.isNotEmpty) {
        final (:start, :open) = foldingStack.removeLast();
        foldingRanges.add((
          start: start,
          end: lineIndex - lineIndexCorrection,
          level: foldingStack.length,
          open: open,
        ));
      }
    }

    return (
      lines: processedLines,
      foldingRanges: foldingRanges,
    );
  }
}

@immutable
final class CodeLine {
  final String content;
  final List<({int startColumn, int length})> highlights;

  const CodeLine({required this.content, required this.highlights});
}

/// Returns the lines to highlight,
/// or an empty selection if [metadata] omits `highlightLines`.
///
/// Throws a [FormatException] for malformed selections and
/// an [ArgumentError] for an empty value or
/// a line number below 1 or above [lineCount].
NumberRanges _parseHighlightLines(
  Map<String, String?> metadata,
  int lineCount,
) {
  if (!metadata.containsKey('highlightLines')) return const .empty();

  final input = metadata['highlightLines'];
  if (input == null || input.trim().isEmpty) {
    throw ArgumentError.value(
      input,
      'highlightLines',
      'Specify at least one line number or range.',
    );
  }

  final NumberRanges lines;
  try {
    lines = NumberRanges.parse(input);
  } on FormatException catch (e) {
    throw FormatException(
      'Invalid highlightLines value: ${e.message}',
      e.source,
      e.offset,
    );
  }

  // If clipping changes the selection, at least one line is out of bounds.
  if (lines != lines.clip(1, lineCount)) {
    throw ArgumentError.value(
      input,
      'highlightLines',
      lineCount == 0
          ? 'Cannot highlight lines in an empty code block.'
          : 'Highlighted lines must be between 1 and $lineCount.',
    );
  }

  return lines;
}

final RegExp _dartPadHeightPattern = RegExp(r'^([1-9]\d*)(?:px)?$');

/// Returns the DartPad height in pixels, or `400` if [metadata] omits `height`.
///
/// Accepts a positive integer of pixels with an optional `px` suffix.
/// Throws an [ArgumentError] for any other value.
int _parseDartPadHeight(Map<String, String?> metadata) {
  const defaultDartPadHeight = 400;
  if (!metadata.containsKey('height')) return defaultDartPadHeight;

  final rawHeight = metadata['height'] ?? '';
  final match = _dartPadHeightPattern.firstMatch(rawHeight);
  final pixels = match == null ? null : int.tryParse(match.group(1)!);
  if (pixels == null || pixels <= 0) {
    throw ArgumentError.value(
      rawHeight,
      'height',
      'DartPad heights must be a positive whole number of pixels, '
          'such as "520"',
    );
  }

  return pixels;
}

/// Returns the DartPad theme, or `null` if [metadata] omits `theme`.
///
/// Accepts `light`, `dark`, or `auto`.
/// Throws an [ArgumentError] for any other value.
String? _parseDartPadTheme(Map<String, String?> metadata) {
  if (!metadata.containsKey('theme')) return null;

  final rawTheme = metadata['theme'];
  if (const {'light', 'dark', 'auto'}.contains(rawTheme)) {
    return rawTheme;
  }
  throw ArgumentError.value(
    rawTheme,
    'theme',
    'DartPad themes must be "light", "dark", or "auto"',
  );
}

/// Matches a key-value attribute pair, similar to HTML elements.
///
/// Group 1: The attribute key.
/// Group 2: The value if quoted and present.
/// Group 3: The value if unquoted and present.
final RegExp _attributeRegex = RegExp(r'(\w+)(?:=(?:"([^"]*)"|(\S+)))?');

Map<String, String?> _parseAttributes(String input) {
  final matches = _attributeRegex.allMatches(input);

  return {
    for (final match in matches)
      match.group(1)!: match.group(2) ?? match.group(3),
  };
}

extension ThemedSpanToHtml on highlighter.ThemedSpan {
  String? toInlineStyle({String? defaultTheme}) {
    final buffer = StringBuffer();

    for (final MapEntry(key: themeName, value: style) in styleByTheme.entries) {
      final isDefault = themeName == defaultTheme;

      if (style.foregroundColor case final fgColor?) {
        if (isDefault) {
          buffer.write('color: rgba(');
          buffer.write((fgColor.red * 255).round());
          buffer.write(', ');
          buffer.write((fgColor.green * 255).round());
          buffer.write(', ');
          buffer.write((fgColor.blue * 255).round());
          buffer.write(', ');
          buffer.write(fgColor.alpha);
          buffer.write('); ');
        } else {
          buffer.write('--opal-$themeName-color: rgba(');
          buffer.write((fgColor.red * 255).round());
          buffer.write(', ');
          buffer.write((fgColor.green * 255).round());
          buffer.write(', ');
          buffer.write((fgColor.blue * 255).round());
          buffer.write(', ');
          buffer.write(fgColor.alpha);
          buffer.write('); ');
        }
      }

      if (style.fontStyle case final fontStyle?) {
        final fontStyleValue = switch (fontStyle) {
          highlighter.FontStyle.italic => 'italic',
          highlighter.FontStyle.normal => 'normal',
        };

        if (isDefault) {
          buffer.write('font-style: $fontStyleValue; ');
        } else {
          buffer.write('--opal-$themeName-font-style: $fontStyleValue; ');
        }
      }

      if (style.fontWeight case final fontWeight?) {
        if (isDefault) {
          buffer.write('font-weight: ${fontWeight.weight}; ');
        } else {
          buffer.write('--opal-$themeName-font-weight: ${fontWeight.weight}; ');
        }
      }
    }

    final resultingStyle = buffer.toString().trimRight();
    if (resultingStyle.isEmpty) {
      return null;
    }

    return resultingStyle;
  }
}
