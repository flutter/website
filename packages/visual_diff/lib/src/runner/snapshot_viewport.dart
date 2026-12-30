// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:meta/meta.dart';

/// The size and device settings for a screenshot.
@immutable
final class SnapshotViewport {
  /// The viewport name, such as `desktop` or `mobile`.
  final String name;

  /// The viewport width in CSS pixels.
  final int width;

  /// The viewport height in CSS pixels.
  final int height;

  /// The ratio of device pixels to CSS pixels.
  final num deviceScaleFactor;

  /// Whether this viewport simulates a mobile device.
  final bool isMobile;

  /// Whether this viewport supports touch events.
  final bool hasTouch;

  /// Creates a viewport with the specified size and device settings.
  const SnapshotViewport({
    required this.name,
    required this.width,
    required this.height,
    this.deviceScaleFactor = 1,
    this.isMobile = false,
    this.hasTouch = false,
  });

  /// A desktop-sized viewport.
  static const SnapshotViewport desktop = SnapshotViewport(
    name: 'desktop',
    width: 1280,
    height: 800,
  );

  /// A phone-sized viewport with touch support.
  static const SnapshotViewport mobile = SnapshotViewport(
    name: 'mobile',
    width: 375,
    height: 667,
    isMobile: true,
    hasTouch: true,
  );

  /// All of the predefined viewports.
  static const List<SnapshotViewport> all = [desktop, mobile];
}
