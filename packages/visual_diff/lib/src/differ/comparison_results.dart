// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:path/path.dart' as path;

import '../models/diff_manifest.dart';
import '../routes.dart';
import 'metadata_file.dart';

/// Deletes comparison results that a new baseline makes outdated.
///
/// Removes the report entries, current screenshots, and diff masks in
/// [visualDiffDirectory] for the screenshots named [filenames].
/// For other viewports of the same routes, updates the page metadata.
/// If [filenames] is omitted, removes all results.
void discardComparisonResults(
  Directory visualDiffDirectory, {
  Set<String>? filenames,
}) {
  final manifestFile = File(
    path.join(visualDiffDirectory.path, 'diff_manifest.json'),
  );
  final screenshotDirectories = [
    for (final name in const ['current', 'diff'])
      Directory(path.join(visualDiffDirectory.path, name)),
  ];

  if (filenames == null) {
    for (final entity in [manifestFile, ...screenshotDirectories]) {
      if (entity.existsSync()) entity.deleteSync(recursive: true);
    }
    return;
  }

  for (final directory in screenshotDirectories) {
    for (final filename in filenames) {
      final file = File(path.join(directory.path, filename));
      if (file.existsSync()) file.deleteSync();
    }
  }

  if (!manifestFile.existsSync()) return;
  final DiffManifest manifest;
  try {
    manifest = DiffManifest.loadFromFile(manifestFile);
  } catch (_) {
    // Later comparisons can't use an invalid report.
    manifestFile.deleteSync();
    return;
  }

  final [baselineMetadata, currentMetadata] = [
    for (final name in const ['baseline', 'current'])
      readMetadataFile(
        File(path.join(visualDiffDirectory.path, name, 'metadata.json')),
      ),
  ];
  final routes = {
    for (final filename in filenames) parseSnapshotName(filename).route,
  };
  DiffManifest.fromEntries(
    site: manifest.site,
    baseRef: manifest.baseRef,
    timestamp: manifest.timestamp,
    entries: [
      for (final entry in manifest.entries)
        if (!filenames.contains(entry.filename))
          if (routes.contains(entry.route) && !entry.isBaselineOnly)
            entry.withMetadata(
              baseline: baselineMetadata[entry.route] ?? entry.baselineMetadata,
              current: currentMetadata[entry.route] ?? entry.currentMetadata,
            )
          else
            entry,
    ],
  ).saveToFile(manifestFile);
}
