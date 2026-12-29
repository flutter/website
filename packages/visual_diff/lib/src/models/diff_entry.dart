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

  /// The current screenshot couldn't be captured,
  /// or one of the screenshots couldn't be decoded.
  failed,

  /// The screenshots match or differ by less than the threshold.
  unchanged;

  /// The status label in the comparison report.
  String get label => switch (this) {
    .changed => 'Changed',
    .added => 'Added',
    .removed => 'Removed',
    .failed => 'Failed',
    .unchanged => 'Unchanged',
  };

  /// The status named [value], or [unchanged] if the name is unknown.
  static DiffStatus fromString(String value) => switch (value) {
    'changed' => .changed,
    'added' => .added,
    'removed' => .removed,
    'failed' => .failed,
    _ => .unchanged,
  };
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

  /// The result of comparing the screenshots.
  final DiffStatus status;

  /// The percentage of differing pixels, from 0 to 100.
  final double diffPercentage;

  /// The total number of differing pixels.
  final int diffPixels;

  /// The total number of pixels in the comparison area.
  final int totalPixels;

  /// The width of the comparison area in pixels.
  final int width;

  /// The height of the comparison area in pixels.
  final int height;

  /// The path to the baseline screenshot relative to the report directory.
  final String? baselineRelativePath;

  /// The path to the current screenshot relative to the report directory.
  final String? currentRelativePath;

  /// The path to the diff mask relative to the report directory.
  final String? diffRelativePath;

  /// The page metadata for the current build.
  final HeaderMetadata? currentMetadata;

  /// The page metadata for the baseline.
  final HeaderMetadata? baselineMetadata;

  /// The changes to the page metadata.
  final HeaderDiff? headerDiff;

  /// The error message if [status] is [DiffStatus.failed].
  final String? errorMessage;

  /// Creates an entry with the specified comparison results.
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
    this.currentMetadata,
    this.baselineMetadata,
    this.headerDiff,
    this.errorMessage,
  });

  /// Whether [status] is [DiffStatus.changed] or the page metadata changed.
  bool get hasDiff => status == .changed || hasHeaderDiff;

  /// Whether the page title, canonical URL, or meta tags changed.
  bool get hasHeaderDiff => headerDiff?.hasDiff ?? false;

  /// Whether this entry only lists a baseline screenshot
  /// that hasn't been compared with a current one.
  bool get isBaselineOnly => currentRelativePath == 'baseline/$filename';

  /// Creates a copy of this entry with the specified page metadata
  /// and an updated [headerDiff].
  DiffEntry withMetadata({
    required HeaderMetadata? baseline,
    required HeaderMetadata? current,
  }) => DiffEntry(
    id: id,
    route: route,
    viewport: viewport,
    filename: filename,
    status: status,
    diffPercentage: diffPercentage,
    diffPixels: diffPixels,
    totalPixels: totalPixels,
    width: width,
    height: height,
    baselineRelativePath: baselineRelativePath,
    currentRelativePath: currentRelativePath,
    diffRelativePath: diffRelativePath,
    baselineMetadata: baseline,
    currentMetadata: current,
    headerDiff: HeaderDiff.compare(baseline, current),
    errorMessage: errorMessage,
  );

  /// Converts this entry to a JSON-encodable map.
  Map<String, Object?> toJson() => {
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
    'currentMetadata': ?currentMetadata?.toJson(),
    'baselineMetadata': ?baselineMetadata?.toJson(),
    'headerDiff': ?headerDiff?.toJson(),
    'errorMessage': ?errorMessage,
  };

  /// Creates an entry from [json] in the format produced by [toJson].
  factory DiffEntry.fromJson(Map<String, Object?> json) => DiffEntry(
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
    currentMetadata: switch (json['currentMetadata']) {
      final Map<String, Object?> metadata => HeaderMetadata.fromJson(metadata),
      _ => null,
    },
    baselineMetadata: switch (json['baselineMetadata']) {
      final Map<String, Object?> metadata => HeaderMetadata.fromJson(metadata),
      _ => null,
    },
    headerDiff: switch (json['headerDiff']) {
      final Map<String, Object?> diff => HeaderDiff.fromJson(diff),
      _ => null,
    },
    errorMessage: json['errorMessage'] as String?,
  );
}
