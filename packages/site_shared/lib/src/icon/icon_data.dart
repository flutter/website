// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// Holds the SVG path data for a Material Symbols icon.
final class IconData {
  /// Creates an [IconData] with the given SVG [path] `d` attribute.
  const IconData(this.path);

  /// The SVG path `d` attribute for this icon.
  final String path;
}
