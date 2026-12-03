// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:jaspr/jaspr.dart';

import 'button.dart';

/// HTML data attribute storing the text copied by [StaticCopyButton].
const String staticCopyAttribute = 'data-copy';

/// A server-rendered button that copies [toCopy] to the user's clipboard when
/// clicked.
///
/// Click handling is delegated to a single document-level listener registered
/// by `setUpStaticCopyButtons`, avoiding per-button client hydration.
///
/// To copy the contents of a code block, use `CodeBlockCopyButton` instead.
final class StaticCopyButton extends StatelessComponent {
  const StaticCopyButton({
    super.key,
    required this.toCopy,
    required this.buttonText,
  });

  /// The text to copy to the clipboard.
  final String toCopy;

  /// The label of the button, restored after copy feedback is shown.
  final String buttonText;

  @override
  Component build(BuildContext context) => Button(
    style: ButtonStyle.filled,
    classes: const ['copy-button'],
    title: 'Copy $toCopy to your clipboard.',
    content: buttonText,
    attributes: {'type': 'button', staticCopyAttribute: toCopy},
  );
}
