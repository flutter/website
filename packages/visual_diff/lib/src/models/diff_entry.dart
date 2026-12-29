// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:meta/meta.dart';

import 'header_metadata.dart';

/// The result of comparing screenshots for one route and viewport.
enum DiffStatus {
  /// The visual difference meets the comparison threshold.
  changed,

  /// Only the current build has a screenshot.
  added,

  /// Only the baseline has a screenshot.
  removed,

  /// The runner couldn't capture the current screenshot.
  failed,

  /// The screenshots match or differ by less than the threshold.
  unchanged;

  /// The status label in the comparison report.
  String get label => switch (this) {
    DiffStatus.changed => 'Changed',
    DiffStatus.added => 'Added',
    DiffStatus.removed => 'Removed',
    DiffStatus.failed => 'Failed',
    DiffStatus.unchanged => 'Unchanged',
  };

  /// The status with the given name, or [unchanged] for an unknown name.
  static DiffStatus fromString(String value) => switch (value) {
    'changed' => DiffStatus.changed,
    'added' => DiffStatus.added,
    'removed' => DiffStatus.removed,
    'failed' => DiffStatus.failed,
    _ => DiffStatus.unchanged,
  };
}

/// The smallest rectangle containing all changed pixels.
@immutable
final class DiffBoundingBox {
  final int minX;
  final int minY;
  final int maxX;
  final int maxY;

  const DiffBoundingBox({
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
  });

  int get width => maxX - minX + 1;
  int get height => maxY - minY + 1;

  Map<String, dynamic> toJson() => {
    'minX': minX,
    'minY': minY,
    'maxX': maxX,
    'maxY': maxY,
    'width': width,
    'height': height,
  };

  factory DiffBoundingBox.fromJson(Map<String, dynamic> json) =>
      DiffBoundingBox(
        minX: json['minX'] as int? ?? 0,
        minY: json['minY'] as int? ?? 0,
        maxX: json['maxX'] as int? ?? 0,
        maxY: json['maxY'] as int? ?? 0,
      );
}

/// The comparison results for one route and viewport.
@immutable
final class DiffEntry {
  /// The screenshot filename without its extension.
  final String id;

  /// The route path, such as `/reference/flutter-cli`.
  final String route;

  /// The viewport name, such as `desktop` or `mobile`.
  final String viewport;

  /// The PNG filename, such as `reference__flutter-cli@desktop.png`.
  final String filename;

  /// The visual regression status.
  final DiffStatus status;

  /// The percentage of differing pixels (0.0 to 100.0).
  final double diffPercentage;

  /// The total number of differing pixels.
  final int diffPixels;

  /// The total number of pixels in the comparison area.
  final int totalPixels;

  /// The width in pixels.
  final int width;

  /// The height in pixels.
  final int height;

  /// The path to the baseline screenshot relative to the report directory.
  final String? baselineRelativePath;

  /// The path to the current screenshot relative to the report directory.
  final String? currentRelativePath;

  /// The path to the diff mask relative to the report directory.
  final String? diffRelativePath;

  /// Bounding box of all detected changes.
  final DiffBoundingBox? boundingBox;

  /// The page metadata for the current build.
  final HeaderMetadata? currentMetadata;

  /// The page metadata for the baseline.
  final HeaderMetadata? baselineMetadata;

  /// The changes to the page metadata.
  final HeaderDiff? headerDiff;

  /// The error message if the runner couldn't capture this screenshot.
  final String? errorMessage;

  const DiffEntry({
    required this.id,
    required this.route,
    required this.viewport,
    required this.filename,
    required this.status,
    required this.diffPercentage,
    required this.diffPixels,
    required this.totalPixels,
    required this.width,
    required this.height,
    this.baselineRelativePath,
    this.currentRelativePath,
    this.diffRelativePath,
    this.boundingBox,
    this.currentMetadata,
    this.baselineMetadata,
    this.headerDiff,
    this.errorMessage,
  });

  /// Whether the screenshots or page metadata differ.
  bool get hasDiff => status == DiffStatus.changed || hasHeaderDiff;

  /// Whether the page title, canonical URL, or meta tags changed.
  bool get hasHeaderDiff => headerDiff?.hasDiff ?? false;

  Map<String, dynamic> toJson() => {
    'id': id,
    'route': route,
    'viewport': viewport,
    'filename': filename,
    'status': status.name,
    'diffPercentage': diffPercentage,
    'diffPixels': diffPixels,
    'totalPixels': totalPixels,
    'width': width,
    'height': height,
    'baselineRelativePath': baselineRelativePath,
    'currentRelativePath': currentRelativePath,
    'diffRelativePath': diffRelativePath,
    if (boundingBox != null) 'boundingBox': boundingBox!.toJson(),
    if (currentMetadata != null) 'currentMetadata': currentMetadata!.toJson(),
    if (baselineMetadata != null)
      'baselineMetadata': baselineMetadata!.toJson(),
    if (headerDiff != null) 'headerDiff': headerDiff!.toJson(),
    if (errorMessage != null) 'errorMessage': errorMessage,
  };

  factory DiffEntry.fromJson(Map<String, dynamic> json) => DiffEntry(
    id: json['id'] as String,
    route: json['route'] as String,
    viewport: json['viewport'] as String,
    filename: json['filename'] as String,
    status: DiffStatus.fromString(json['status'] as String? ?? 'unchanged'),
    diffPercentage: (json['diffPercentage'] as num?)?.toDouble() ?? 0.0,
    diffPixels: json['diffPixels'] as int? ?? 0,
    totalPixels: json['totalPixels'] as int? ?? 0,
    width: json['width'] as int? ?? 0,
    height: json['height'] as int? ?? 0,
    baselineRelativePath: json['baselineRelativePath'] as String?,
    currentRelativePath: json['currentRelativePath'] as String?,
    diffRelativePath: json['diffRelativePath'] as String?,
    boundingBox: json['boundingBox'] != null
        ? DiffBoundingBox.fromJson(
            json['boundingBox'] as Map<String, dynamic>,
          )
        : null,
    currentMetadata: json['currentMetadata'] != null
        ? HeaderMetadata.fromJson(
            json['currentMetadata'] as Map<String, dynamic>,
          )
        : null,
    baselineMetadata: json['baselineMetadata'] != null
        ? HeaderMetadata.fromJson(
            json['baselineMetadata'] as Map<String, dynamic>,
          )
        : null,
    headerDiff: json['headerDiff'] != null
        ? HeaderDiff.fromJson(json['headerDiff'] as Map<String, dynamic>)
        : null,
    errorMessage: json['errorMessage'] as String?,
  );
}
