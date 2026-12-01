// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Holds the SVG path data for a Material Symbols icon.
final class IconData {
  /// Creates an [IconData] with the given [outlinedPath] and optional
  /// [filledPath].
  const IconData(
    this.outlinedPath, {
    this.filledPath,
  });

  /// The SVG path `d` attribute for the outlined variant.
  final String outlinedPath;

  /// The SVG path `d` attribute for the filled variant, if different from
  /// [outlinedPath].
  final String? filledPath;

  /// Returns the SVG path `d` attribute for this icon.
  String path({bool filled = false}) =>
      filled ? (filledPath ?? outlinedPath) : outlinedPath;
}
