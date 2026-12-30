// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:meta/meta.dart';
import 'package:path/path.dart' as path;

import '../models/diff_entry.dart';
import '../models/diff_manifest.dart';
import '../models/header_metadata.dart';
import '../routes.dart';
import 'metadata_file.dart';
import 'pixel_differ.dart';

/// Whether [a] and [b] contain the same bytes.
bool _bytesEqual(Uint8List a, Uint8List b) {
  if (identical(a, b)) return true;
  if (a.lengthInBytes != b.lengthInBytes) return false;
  if (a.offsetInBytes % 8 != 0 || b.offsetInBytes % 8 != 0) {
    for (var i = 0; i < a.lengthInBytes; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
  final wordsA = a.buffer.asUint64List(a.offsetInBytes, a.lengthInBytes ~/ 8);
  final wordsB = b.buffer.asUint64List(b.offsetInBytes, b.lengthInBytes ~/ 8);
  for (var i = 0; i < wordsA.length; i++) {
    if (wordsA[i] != wordsB[i]) return false;
  }
  final offset = wordsA.length * 8;
  for (var i = offset; i < a.lengthInBytes; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Whether [a] and [b] contain the same bytes, exposed for testing.
@visibleForTesting
bool bytesEqualForTesting(Uint8List a, Uint8List b) => _bytesEqual(a, b);

/// Reads the dimensions from the PNG header without decoding the image.
({int width, int height}) _readPngDimensions(Uint8List bytes) {
  if (bytes case [0x89, 0x50, 0x4E, 0x47, ...] when bytes.length >= 24) {
    final data = ByteData.sublistView(bytes);
    return (width: data.getUint32(16), height: data.getUint32(20));
  }
  return (width: 0, height: 0);
}

/// Reads the dimensions of the PNG in [file],
/// decoding the image only if its header is invalid.
({int width, int height}) _readImageDimensions(File file) {
  final bytes = file.readAsBytesSync();
  final dimensions = _readPngDimensions(bytes);
  if (dimensions.width > 0 && dimensions.height > 0) return dimensions;

  final image = _tryDecodePng(bytes);
  return (width: image?.width ?? 0, height: image?.height ?? 0);
}

/// Decodes a PNG or returns `null` if [bytes] are invalid.
img.Image? _tryDecodePng(Uint8List bytes) {
  try {
    return img.decodePng(bytes);
  } catch (_) {
    return null;
  }
}

/// Reads the error message of each failed capture, keyed by filename.
Map<String, String> _readFailures(File file) {
  if (!file.existsSync()) return const {};
  try {
    final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    return json.map((key, value) => MapEntry(key, value.toString()));
  } catch (_) {
    return const {};
  }
}

/// Finds the PNG files in [directory], keyed by filename.
Map<String, File> _findPngFiles(Directory directory) {
  if (!directory.existsSync()) return const {};
  return {
    for (final entity in directory.listSync())
      if (entity is File && entity.path.endsWith('.png'))
        path.basename(entity.path): entity,
  };
}

/// A tool for comparing two sets of screenshots and page metadata.
final class BatchDiffer {
  /// The comparator for each pair of screenshots.
  final PixelDiffer pixelDiffer;

  /// Creates a differ that compares screenshots with [pixelDiffer].
  const BatchDiffer({this.pixelDiffer = const PixelDiffer()});

  /// Compares the screenshots in [baselineDir] and [currentDir].
  ///
  /// Writes diff masks to [diffOutputDir] and the report to [manifestFile].
  /// If [targetRoutes] is nonempty, compares only those routes
  /// and retains previous results for other routes.
  /// To compare only specific viewports, pass their names as [targetViewports].
  /// To compare only specific screenshots and retain all other results,
  /// pass their filenames as [targetFilenames] instead.
  Future<DiffManifest> run({
    required Directory baselineDir,
    required Directory currentDir,
    required Directory diffOutputDir,
    required File manifestFile,
    required String site,
    required String baseRef,
    Set<String>? targetRoutes,
    Set<String>? targetViewports,
    Set<String>? targetFilenames,
    Map<String, HeaderMetadata>? baselineMetadata,
    Map<String, HeaderMetadata>? currentMetadata,
    void Function(String message)? onProgress,
  }) async {
    final log = onProgress ?? print;

    diffOutputDir.createSync(recursive: true);

    final baselineFiles = _findPngFiles(baselineDir);
    final currentFiles = _findPngFiles(currentDir);

    final baselineMetaMap = {
      ...readMetadataFile(File(path.join(baselineDir.path, 'metadata.json'))),
      ...?baselineMetadata,
    };

    final currentMetaFile = File(path.join(currentDir.path, 'metadata.json'));
    final currentMetaMap = {
      ...readMetadataFile(currentMetaFile),
      ...?currentMetadata,
    };
    if (currentMetadata != null) {
      try {
        const encoder = JsonEncoder.withIndent('  ');
        final json = currentMetaMap.map((k, v) => MapEntry(k, v.toJson()));
        currentMetaFile.writeAsStringSync(encoder.convert(json));
      } catch (_) {}
    }

    // Distinguish failed captures from screenshots for removed pages.
    final failures = _readFailures(
      File(path.join(currentDir.path, 'failed.json')),
    );

    final allFilenames = <String>{
      ...baselineFiles.keys,
      ...currentFiles.keys,
      ...failures.keys,
    }.toList()..sort();

    final targets = targetFilenames != null
        ? {for (final name in targetFilenames) parseSnapshotName(name).route}
        : targetRoutes?.map(normalizeRoute).toSet() ?? const <String>{};
    final viewports = targetViewports ?? const {};
    bool isSelected(String filename) {
      if (targetFilenames != null) return targetFilenames.contains(filename);
      final (:route, :viewport) = parseSnapshotName(filename);
      return (targets.isEmpty || targets.contains(route)) &&
          (viewports.isEmpty || viewports.contains(viewport));
    }

    final selectedFilenames = allFilenames.where(isSelected).toList();

    final count = selectedFilenames.length;
    final screenshots = count == 1 ? '1 screenshot' : '$count screenshots';
    final scope = [
      if (targets.length == 1)
        ' for 1 route'
      else if (targets.isNotEmpty)
        ' for ${targets.length} routes',
      if (viewports.isNotEmpty) ' (${viewports.join(', ')})',
    ].join();
    log('Comparing $screenshots$scope...');

    final entries = <DiffEntry>[];
    final stopwatch = Stopwatch()..start();

    for (final (i, filename) in selectedFilenames.indexed) {
      final (:route, viewport: _) = parseSnapshotName(filename);
      final entry = _compareScreenshot(
        filename,
        baselineFile: baselineFiles[filename],
        currentFile: currentFiles[filename],
        diffFile: File(path.join(diffOutputDir.path, filename)),
        baselineMetadata: baselineMetaMap[route],
        currentMetadata: currentMetaMap[route],
        captureError: failures[filename],
      );
      entries.add(entry);

      final message = switch (entry.status) {
        .failed => 'Capture failed: $filename',
        .added => 'Added: $filename',
        .removed => 'Removed: $filename',
        .changed =>
          'Changed: $filename '
              '(${entry.diffPercentage.toStringAsFixed(2)}%, '
              '${entry.diffPixels} px)',
        .unchanged when entry.hasHeaderDiff =>
          'Metadata changed: $filename '
              '(${_describeChanges(entry.headerDiff!)})',
        .unchanged when targetRoutes?.isNotEmpty ?? false =>
          'Unchanged: $filename',
        .unchanged => null,
      };
      if (message != null) log('  [${i + 1}/$count] $message');
    }

    final elapsed = (stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(1);

    final allEntries = [
      if (targetFilenames != null || targets.isNotEmpty)
        ..._retainEntries(
          manifestFile: manifestFile,
          filenames: allFilenames,
          baselineFiles: baselineFiles,
          currentFiles: currentFiles,
          baselineMetadata: baselineMetaMap,
          currentMetadata: currentMetaMap,
          targets: targets,
          isSelected: isSelected,
        ),
      ...entries,
    ];

    // List the largest visual changes first within each status.
    const order = <DiffStatus>[
      .changed,
      .added,
      .removed,
      .unchanged,
      .failed,
    ];
    allEntries.sort((a, b) {
      if (a.status != b.status) {
        return order.indexOf(a.status).compareTo(order.indexOf(b.status));
      }
      return b.diffPercentage.compareTo(a.diffPercentage);
    });

    final manifest = DiffManifest.fromEntries(
      site: site,
      baseRef: baseRef,
      entries: allEntries,
    );

    manifest.saveToFile(manifestFile);
    log(
      'Comparison finished in $elapsed s.\n'
      'Screenshots in the report: ${manifest.changedCount} changed, '
      '${manifest.addedCount} added, ${manifest.removedCount} removed, '
      '${manifest.failedCount} failed, ${manifest.unchangedCount} unchanged.\n'
      'Screenshots with metadata changes: ${manifest.metadataChangedCount}',
    );

    return manifest;
  }

  /// Compares the screenshots named [filename] and the metadata of their page.
  DiffEntry _compareScreenshot(
    String filename, {
    required File? baselineFile,
    required File? currentFile,
    required File diffFile,
    required HeaderMetadata? baselineMetadata,
    required HeaderMetadata? currentMetadata,
    required String? captureError,
  }) {
    // Discard the mask from an earlier comparison.
    if (diffFile.existsSync()) {
      diffFile.deleteSync();
    }

    final (:route, :viewport) = parseSnapshotName(filename);
    DiffEntry createEntry(
      DiffStatus status, {
      required ({int width, int height}) size,
      PixelDiffResult? diff,
      String? errorMessage,
    }) {
      final totalPixels = size.width * size.height;
      final isUnchanged = status == .unchanged;
      return DiffEntry(
        id: path.basenameWithoutExtension(filename),
        route: route,
        viewport: viewport,
        filename: filename,
        status: status,
        diffPercentage: isUnchanged ? 0 : diff?.diffPercentage ?? 100,
        diffPixels: isUnchanged ? 0 : diff?.diffPixels ?? totalPixels,
        totalPixels: diff?.totalPixels ?? totalPixels,
        width: size.width,
        height: size.height,
        baselineRelativePath: baselineFile != null
            ? 'baseline/$filename'
            : null,
        // A failed capture can leave behind a screenshot from an earlier run.
        currentRelativePath: currentFile != null && status != .failed
            ? 'current/$filename'
            : null,
        diffRelativePath: status == .changed ? 'diff/$filename' : null,
        baselineMetadata: baselineMetadata,
        currentMetadata: currentMetadata,
        headerDiff: HeaderDiff.compare(baselineMetadata, currentMetadata),
        errorMessage: errorMessage,
      );
    }

    if (captureError != null) {
      return createEntry(
        .failed,
        size: baselineFile != null
            ? _readImageDimensions(baselineFile)
            : (width: 0, height: 0),
        errorMessage: captureError,
      );
    }
    if (baselineFile == null) {
      return createEntry(.added, size: _readImageDimensions(currentFile!));
    }
    if (currentFile == null) {
      return createEntry(.removed, size: _readImageDimensions(baselineFile));
    }

    // Skip decoding when the PNG files match byte for byte.
    final baselineBytes = baselineFile.readAsBytesSync();
    final currentBytes = currentFile.readAsBytesSync();
    if (_bytesEqual(baselineBytes, currentBytes)) {
      return createEntry(.unchanged, size: _readPngDimensions(currentBytes));
    }

    final baselineImage = _tryDecodePng(baselineBytes);
    final currentImage = _tryDecodePng(currentBytes);
    if (baselineImage == null || currentImage == null) {
      final source = baselineImage == null ? 'baseline' : 'current';
      return createEntry(
        .failed,
        size: _readPngDimensions(baselineBytes),
        errorMessage: 'Could not decode the $source screenshot.',
      );
    }

    // Different PNG encodings can still produce identical pixels.
    final diff = pixelDiffer.compare(baselineImage, currentImage);
    if (diff case PixelDiffResult(hasDiff: true, :final diffImage?)) {
      diffFile.writeAsBytesSync(img.encodePng(diffImage));
      return createEntry(
        .changed,
        size: (width: diffImage.width, height: diffImage.height),
        diff: diff,
      );
    }
    return createEntry(
      .unchanged,
      size: (width: baselineImage.width, height: baselineImage.height),
      diff: diff,
    );
  }

  /// Finds the entries to keep for screenshots outside the current comparison.
  ///
  /// These can include other viewports of the routes in [targets].
  static List<DiffEntry> _retainEntries({
    required File manifestFile,
    required List<String> filenames,
    required Map<String, File> baselineFiles,
    required Map<String, File> currentFiles,
    required Map<String, HeaderMetadata> baselineMetadata,
    required Map<String, HeaderMetadata> currentMetadata,
    required Set<String> targets,
    required bool Function(String filename) isSelected,
  }) {
    final retained = <String, DiffEntry>{};
    if (manifestFile.existsSync()) {
      try {
        for (final entry in DiffManifest.loadFromFile(manifestFile).entries) {
          final route = entry.route;
          if (isSelected(entry.filename)) continue;
          if (!targets.contains(route)) {
            retained[entry.filename] = entry;
          } else if (!entry.isBaselineOnly) {
            // Viewports share the metadata from the latest capture.
            retained[entry.filename] = entry.withMetadata(
              baseline: baselineMetadata[route],
              current: currentMetadata[route],
            );
          }
        }
      } catch (_) {}
    }

    // List baseline screenshots of other routes
    // that the previous report doesn't include.
    for (final filename in filenames) {
      final (:route, :viewport) = parseSnapshotName(filename);
      final baselineFile = baselineFiles[filename];
      if (baselineFile == null ||
          retained.containsKey(filename) ||
          targets.contains(route)) {
        continue;
      }
      final (:width, :height) = _readImageDimensions(baselineFile);
      final currentSource = currentFiles.containsKey(filename)
          ? 'current'
          : 'baseline';
      retained[filename] = DiffEntry(
        id: path.basenameWithoutExtension(filename),
        route: route,
        viewport: viewport,
        filename: filename,
        status: .unchanged,
        diffPercentage: 0,
        diffPixels: 0,
        totalPixels: width * height,
        width: width,
        height: height,
        baselineRelativePath: 'baseline/$filename',
        currentRelativePath: '$currentSource/$filename',
      );
    }
    return retained.values.toList();
  }

  static String _describeChanges(HeaderDiff diff) => [
    if (diff.titleChanged) 'title',
    if (diff.canonicalChanged) 'canonical URL',
    if (diff.metaChanges.isNotEmpty) 'meta tags: ${diff.metaChanges.length}',
  ].join(', ');
}
