// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:number_ranges/number_ranges.dart';

import '../../material_symbols.dart';
import '../../util.dart';
import 'client/collapse_button.dart';
import 'code_block_copy_button.dart';
import 'icon.dart';

/// A rendered code block with support for syntax highlighting,
/// line highlighting, filenames, language specifying,
/// line numbers, and more.
final class WrappedCodeBlock extends StatelessComponent {
  const WrappedCodeBlock({
    super.key,
    required this.content,
    required this.language,
    this.title,
    this.highlightLines = const .empty(),
    this.addedLines = const .empty(),
    this.removedLines = const .empty(),
    this.foldingRanges = const [],
    this.languagesToHide = const {'plaintext', 'console'},
    this.tag,
    this.initialLineNumber = 1,
    this.showLineNumbers = false,
    this.showCopyButton = true,
    this.collapsed = false,
    this.actions = const [],
  });

  final List<List<Component>> content;

  final String language;
  final String? title;

  final NumberRanges highlightLines;
  final NumberRanges addedLines;
  final NumberRanges removedLines;
  final List<FoldingRange> foldingRanges;
  final Set<String> languagesToHide;
  final CodeBlockTag? tag;
  final int initialLineNumber;

  final bool showLineNumbers;
  final bool showCopyButton;
  final bool collapsed;
  final List<Component> actions;

  Map<int, Component> _buildCodeLineChildren() {
    final children = <int, Component>{
      for (var lineIndex = 0; lineIndex < content.length; lineIndex += 1)
        lineIndex: _buildCodeLine(lineIndex),
    };

    for (final (:start, :end, :level, :open) in foldingRanges) {
      final foldingSummary = children.remove(start - 1);
      final foldedChildren = [
        for (var i = start + 1; i <= end; i += 1) ?children.remove(i - 1),
      ];

      children[start - 1] = details(
        open: open,
        styles: Styles(raw: {'--level': '$level'}),
        [
          summary(
            classes: 'fold-summary',
            [
              const Icon(MaterialSymbols.keyboard_arrow_right),
              foldingSummary ?? const .text('...'),
            ],
          ),
          ...foldedChildren,
        ],
      );
    }

    return children;
  }

  Component _buildCodeLine(int lineIndex) {
    final lineNumber = lineIndex + 1;
    final lineSpans = content[lineIndex];

    return span(
      classes: [
        'line',
        if (highlightLines.contains(lineNumber)) 'highlighted-line',
        if (removedLines.contains(lineNumber)) 'removed-line',
        if (addedLines.contains(lineNumber)) 'added-line',
      ].toClasses,
      attributes: {
        if (showLineNumbers) 'data-line': '${initialLineNumber + lineIndex}',
      },
      [
        if (lineSpans.isEmpty)
          // Add a zero-width space when empty
          // so that the line isn't collapsed to 0 height.
          const span(
            styles: Styles(userSelect: UserSelect.none),
            [.text('\u200b')],
          )
        else
          span(lineSpans),
        const .text('\n'),
      ],
    );
  }

  @override
  Component build(BuildContext context) {
    final children = _buildCodeLineChildren();

    return div(
      classes: [
        'code-block-wrapper language-$language',
        if (collapsed) 'collapsed',
      ].toClasses,
      [
        if (title case final title?)
          div(classes: 'code-block-header', [
            span([
              .text(title),
            ]),
            if (actions.isNotEmpty) ...actions,
            if (collapsed) const CollapseButton(),
          ]),
        div(
          classes: [
            'code-block-body',
            if (tag case final codeTag?) ...['has-tag', codeTag.parentClass],
          ].toClasses,
          [
            if (tag case final codeTag?)
              span(
                classes: 'code-block-tag',
                [.text(codeTag.spanContent)],
              ),
            if (!languagesToHide.contains(language))
              span(
                classes: 'code-block-language',
                attributes: {'title': 'Language $language'},
                [.text(language)],
              ),
            pre(
              classes: [
                if (showLineNumbers) 'show-line-numbers',
                if (foldingRanges.isNotEmpty) 'show-folding-ranges',
                'opal',
              ].toClasses,
              attributes: {'tabindex': '0'},
              [
                code([
                  for (var i = 0; i < content.length; i += 1) ?children[i],
                ]),
              ],
            ),
            if (showCopyButton) const CodeBlockCopyButton(),
          ],
        ),
      ],
    );
  }
}

/// A tag that can be applied to a code block.
enum CodeBlockTag {
  good('good', parentClass: 'tag-good'),
  bad('bad', parentClass: 'tag-bad'),
  passesStaticAnalysis('static analysis: success', parentClass: 'passes-sa'),
  failsStaticAnalysis('static analysis: failure', parentClass: 'fails-sa'),
  runtimeSuccess('runtime: success', parentClass: 'runtime-success'),
  runtimeFailure('runtime: failure', parentClass: 'runtime-fail');

  const CodeBlockTag(this.spanContent, {required this.parentClass});

  final String spanContent;
  final String parentClass;

  static CodeBlockTag parse(String tag) => switch (tag) {
    'good' => good,
    'bad' => bad,
    'passes-sa' => passesStaticAnalysis,
    'fails-sa' => failsStaticAnalysis,
    'runtime-success' => runtimeSuccess,
    'runtime-fail' => runtimeFailure,
    _ => throw ArgumentError('Unknown tag for code blocks: $tag'),
  };
}

typedef FoldingRange = ({int start, int end, int level, bool open});
