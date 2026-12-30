// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;

import '../models/header_metadata.dart';
import '../routes.dart';
import 'content_hasher.dart';
import 'header_extractor.dart';
import 'snapshot_viewport.dart';

/// Saves the screenshots, page metadata, and failures from a capture run.
final class SnapshotRecorder {
  /// The directory to save the screenshots and other results in.
  final Directory outputDirectory;

  /// The viewports to capture for each route.
  final List<SnapshotViewport> viewports;

  /// The directory of the site build, if available.
  final Directory? buildDirectory;

  /// The directory of baseline screenshots to reuse, if available.
  final Directory? baselineDirectory;

  /// The fallback page metadata for reused screenshots, keyed by route.
  final Map<String, HeaderMetadata> baselineMetadata;

  /// Called with each progress message.
  final void Function(String message) log;

  /// Called with the filename of each screenshot after saving it.
  final void Function(String filename)? onSaved;

  final int? _expectedCount;
  final SiteContentHashes? _baselineHashes;

  /// The combined hash of the site's CSS.
  final String _globalAssetsHash;

  /// The page metadata collected during this run, keyed by route.
  final Map<String, HeaderMetadata> metadata = {};

  /// The hash of each page's content before capture, keyed by route.
  final Map<String, String> _pageHashes = {};

  /// The hash of the content in each saved screenshot, keyed by filename.
  final Map<String, String?> _savedHashes = {};

  /// The error message for each failed capture, keyed by filename.
  final Map<String, String> _failures = {};

  /// Creates a recorder that saves results in [outputDirectory].
  ///
  /// If [baselineHashes] is omitted, loads the hashes from [baselineDirectory].
  SnapshotRecorder({
    required this.outputDirectory,
    required this.viewports,
    required this.log,
    this.onSaved,
    this.buildDirectory,
    this.baselineDirectory,
    SiteContentHashes? baselineHashes,
    Map<String, HeaderMetadata>? baselineMetadata,
    int? expectedTotalRoutes,
  }) : baselineMetadata = baselineMetadata ?? const {},
       _expectedCount = expectedTotalRoutes != null
           ? expectedTotalRoutes * viewports.length
           : null,
       _baselineHashes =
           baselineHashes ??
           (baselineDirectory != null
               ? SiteContentHashes.loadFromFile(
                   SiteContentHashes.fileIn(baselineDirectory),
                 )
               : null),
       _globalAssetsHash = buildDirectory != null
           ? SiteContentHashes.computeGlobalAssetsHash(buildDirectory)
           : '' {
    outputDirectory.createSync(recursive: true);
  }

  /// The number of screenshots saved, including reused screenshots.
  int get capturedCount => _savedHashes.length;

  /// The completed share of the expected screenshots, if known.
  String get _progress => _expectedCount != null
      ? '[$capturedCount/$_expectedCount]'
      : '[$capturedCount]';

  /// Copies the baseline screenshots of [route] if its content is unchanged.
  ///
  /// Returns whether the screenshots for all [viewports] were reused.
  bool tryReuseBaseline(String route) {
    final buildDirectory = this.buildDirectory;
    if (buildDirectory == null) return false;

    final pageHash = SiteContentHashes.computePageHash(
      buildDirectory,
      route,
      globalAssetsHash: _globalAssetsHash,
    );
    if (pageHash == null) return false;
    _pageHashes[route] = pageHash;

    final baselineDirectory = this.baselineDirectory;
    if (baselineDirectory == null) return false;

    final baselineFiles = {
      for (final viewport in viewports)
        if (snapshotFileName(route, viewport.name) case final filename)
          filename: File(path.join(baselineDirectory.path, filename)),
    };
    final canReuse = baselineFiles.entries.every(
      (entry) =>
          _baselineHashes?.snapshotHashes[entry.key] == pageHash &&
          entry.value.existsSync(),
    );
    if (!canReuse) return false;

    for (final MapEntry(key: filename, value: file) in baselineFiles.entries) {
      file.copySync(path.join(outputDirectory.path, filename));
      _savedHashes[filename] = pageHash;
      onSaved?.call(filename);
    }
    // The baseline metadata can be older than its screenshots.
    if (!readMetadata(route)) {
      if (baselineMetadata[route] case final pageMetadata?) {
        metadata[route] = pageMetadata;
      }
    }
    log('  $_progress Reused baseline for $route');
    return true;
  }

  /// Saves [bytes] as the screenshot of [route] at [viewport].
  Future<void> saveSnapshot(
    String route,
    SnapshotViewport viewport,
    List<int> bytes,
  ) async {
    final filename = snapshotFileName(route, viewport.name);
    await File(path.join(outputDirectory.path, filename)).writeAsBytes(bytes);
    _savedHashes[filename] = _pageHashes[route];
    onSaved?.call(filename);
    log('  $_progress Captured $filename');
  }

  /// Reports that capturing [route] at [viewport] failed with [error].
  ///
  /// Does nothing if the screenshot is already saved.
  void recordFailure(String route, SnapshotViewport viewport, Object error) {
    final filename = snapshotFileName(route, viewport.name);
    if (_savedHashes.containsKey(filename)) return;
    _failures[filename] = error.toString();
    stderr.writeln(
      'Error: Could not capture $route (${viewport.name}).\n$error',
    );
  }

  /// Reads the metadata of [route] from its built HTML if not already read.
  ///
  /// Returns whether the metadata is available.
  bool readMetadata(String route) {
    if (metadata.containsKey(route)) return true;
    final buildDirectory = this.buildDirectory;
    if (buildDirectory == null) return false;

    try {
      final htmlFile = SiteContentHashes.resolveRouteHtmlFile(
        buildDirectory,
        route,
      );
      if (htmlFile == null) return false;
      metadata[route] = extractHeaderMetadataFromHtml(
        htmlFile.readAsStringSync(),
      );
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// Saves the content hashes, page metadata, and failures,
  /// merging them with the results of earlier runs.
  void save() {
    // Keep hashes for screenshots outside this run so later runs can use them.
    final hashesFile = SiteContentHashes.fileIn(outputDirectory);
    final hashes = {
      ...?SiteContentHashes.loadFromFile(hashesFile)?.snapshotHashes,
    };
    for (final MapEntry(key: filename, value: hash) in _savedHashes.entries) {
      if (hash != null) {
        hashes[filename] = hash;
      } else {
        hashes.remove(filename);
      }
    }
    if (hashes.isNotEmpty || hashesFile.existsSync()) {
      SiteContentHashes(snapshotHashes: hashes).saveToFile(hashesFile);
    }

    if (metadata.isNotEmpty) {
      final metadataFile = _outputFile('metadata.json');
      _writeJson(metadataFile, {
        ..._readJson(metadataFile),
        for (final MapEntry(:key, :value) in metadata.entries)
          key: value.toJson(),
      });
    }

    // Keep failures available for --retry-failed until a capture succeeds.
    final failuresFile = _outputFile('failed.json');
    final failures = {
      ..._readJson(failuresFile)..removeWhere(
        (filename, _) => _savedHashes.containsKey(filename),
      ),
      ..._failures,
    };
    if (failures.isNotEmpty) {
      _writeJson(failuresFile, failures);
    } else if (failuresFile.existsSync()) {
      failuresFile.deleteSync();
    }
  }

  File _outputFile(String name) => File(path.join(outputDirectory.path, name));

  static Map<String, Object?> _readJson(File file) {
    if (!file.existsSync()) return {};
    try {
      return jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    } catch (_) {
      return {};
    }
  }

  static void _writeJson(File file, Map<String, Object?> json) {
    const encoder = JsonEncoder.withIndent('  ');
    file.writeAsStringSync(encoder.convert(json));
  }
}
