// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// The browser used to capture screenshots.
enum SnapshotBackend {
  /// Headless Chrome or Chromium controlled by Puppeteer.
  chrome,

  /// A local Obscura server.
  obscura;

  /// The backend named [value], or [chrome] if the name is missing or unknown.
  static SnapshotBackend fromString(String? value) {
    return switch (value?.toLowerCase().trim()) {
      'obscura' => .obscura,
      _ => .chrome,
    };
  }
}
