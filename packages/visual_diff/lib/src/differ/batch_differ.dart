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
import 'pixel_differ.dart';

/// Extracts the route and viewport from a screenshot [filename].
///
/// For example, `reference__flutter-cli@desktop.png` represents
/// the `/reference/flutter-cli` route at the `desktop` viewport.
({String route, String viewport}) parseSnapshotName(String filename) {
  final base = path.basenameWithoutExtension(filename);
  final atIndex = base.indexOf('@');

  final String routeKey;
  final String viewport;

  if (atIndex != -1) {
    routeKey = base.substring(0, atIndex);
    viewport = base.substring(atIndex + 1);
  } else {
    routeKey = base;
    viewport = 'desktop';
  }

  final String route;
  if (routeKey == '__root__') {
    route = '/';
  } else if (routeKey.startsWith('/')) {
    route = routeKey;
  } else {
    final segments = routeKey.split('__');
    route = '/${segments.join('/')}';
  }

  return (route: route, viewport: viewport);
}

String _normalizeTargetRoute(String raw) {
  var route = raw.trim();
  if (!route.startsWith('/')) {
    route = '/$route';
  }
  if (route.length > 1 && route.endsWith('/')) {
    route = route.substring(0, route.length - 1);
  }
  return route;
}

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

@visibleForTesting
bool bytesEqualForTesting(Uint8List a, Uint8List b) => _bytesEqual(a, b);

/// Reads the dimensions from the PNG header without decoding the image.
({int width, int height}) _readPngDimensions(Uint8List bytes) {
  if (bytes.length >= 24 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    final width =
        (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
    final height =
        (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
    return (width: width, height: height);
  }
  return (width: 0, height: 0);
}

/// A tool for comparing two sets of screenshots and page metadata.
final class BatchDiffer {
  final PixelDiffer pixelDiffer;

  const BatchDiffer({this.pixelDiffer = const PixelDiffer()});

  /// Compares the screenshots in [baselineDir] and [currentDir].
  ///
  /// Writes diff masks to [diffOutputDir] and the report to [manifestFile].
  /// If [targetRoutes] is nonempty,
  /// the report retains previous results for other routes.
  Future<DiffManifest> run({
    required Directory baselineDir,
    required Directory currentDir,
    required Directory diffOutputDir,
    required File manifestFile,
    required String site,
    required String baseRef,
    Set<String>? targetRoutes,
    Set<String>? targetViewports,
    Map<String, HeaderMetadata>? baselineMetadata,
    Map<String, HeaderMetadata>? currentMetadata,
    bool verbose = false,
    void Function(String message)? onProgress,
  }) async {
    final log = onProgress ?? print;

    if (!diffOutputDir.existsSync()) {
      diffOutputDir.createSync(recursive: true);
    }

    final baselineFiles = <String, File>{};
    if (baselineDir.existsSync()) {
      for (final entity in baselineDir.listSync()) {
        if (entity is File && entity.path.endsWith('.png')) {
          baselineFiles[path.basename(entity.path)] = entity;
        }
      }
    }

    final currentFiles = <String, File>{};
    if (currentDir.existsSync()) {
      for (final entity in currentDir.listSync()) {
        if (entity is File && entity.path.endsWith('.png')) {
          currentFiles[path.basename(entity.path)] = entity;
        }
      }
    }

    final baselineMetaMap = <String, HeaderMetadata>{};
    final baselineMetaFile = File(path.join(baselineDir.path, 'metadata.json'));
    if (baselineMetaFile.existsSync()) {
      try {
        final json = jsonDecode(
          baselineMetaFile.readAsStringSync(),
        ) as Map<String, dynamic>;
        for (final entry in json.entries) {
          baselineMetaMap[entry.key] = HeaderMetadata.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }
    if (baselineMetadata != null) {
      baselineMetaMap.addAll(baselineMetadata);
    }

    final currentMetaMap = <String, HeaderMetadata>{};
    final currentMetaFile = File(path.join(currentDir.path, 'metadata.json'));
    if (currentMetaFile.existsSync()) {
      try {
        final json = jsonDecode(
          currentMetaFile.readAsStringSync(),
        ) as Map<String, dynamic>;
        for (final entry in json.entries) {
          currentMetaMap[entry.key] = HeaderMetadata.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }
    if (currentMetadata != null) {
      currentMetaMap.addAll(currentMetadata);
      try {
        const encoder = JsonEncoder.withIndent('  ');
        final json = currentMetaMap.map((k, v) => MapEntry(k, v.toJson()));
        currentMetaFile.writeAsStringSync(encoder.convert(json));
      } catch (_) {}
    }

    // Distinguish failed captures from screenshots for removed pages.
    final failedMap = <String, String>{};
    final failedFile = File(path.join(currentDir.path, 'failed.json'));
    if (failedFile.existsSync()) {
      try {
        final json = jsonDecode(
          failedFile.readAsStringSync(),
        ) as Map<String, dynamic>;
        for (final entry in json.entries) {
          failedMap[entry.key] = entry.value.toString();
        }
      } catch (_) {}
    }

    final allFilenames = <String>{
      ...baselineFiles.keys,
      ...currentFiles.keys,
      ...failedMap.keys,
    }.toList()..sort();

    final normalizedTargets = targetRoutes?.map(_normalizeTargetRoute).toSet();

    final List<String> filenamesToDiff;
    final String scope;
    if (normalizedTargets != null && normalizedTargets.isNotEmpty) {
      filenamesToDiff = allFilenames.where((f) {
        final parsed = parseSnapshotName(f);
        if (!normalizedTargets.contains(parsed.route)) {
          return false;
        }
        if (targetViewports != null &&
            targetViewports.isNotEmpty &&
            !targetViewports.contains(parsed.viewport)) {
          return false;
        }
        return true;
      }).toList();
      final count = normalizedTargets.length;
      scope = count == 1 ? ' for 1 route' : ' for $count routes';
    } else if (targetViewports != null && targetViewports.isNotEmpty) {
      filenamesToDiff = allFilenames.where((f) {
        final parsed = parseSnapshotName(f);
        return targetViewports.contains(parsed.viewport);
      }).toList();
      scope = ' (${targetViewports.join(', ')})';
    } else {
      filenamesToDiff = allFilenames;
      scope = '';
    }

    final count = filenamesToDiff.length;
    final screenshots = count == 1 ? '1 screenshot' : '$count screenshots';
    log('Comparing $screenshots$scope...');

    final entries = <DiffEntry>[];
    final stopwatch = Stopwatch()..start();

    for (var i = 0; i < filenamesToDiff.length; i++) {
      final filename = filenamesToDiff[i];
      final progress = '  [${i + 1}/$count]';
      final parsed = parseSnapshotName(filename);
      final id = path.basenameWithoutExtension(filename);

      final baselineFile = baselineFiles[filename];
      final currentFile = currentFiles[filename];

      final bMeta = baselineMetaMap[parsed.route];
      final cMeta = currentMetaMap[parsed.route];
      final headerDiff = HeaderDiff.compare(bMeta, cMeta);

      void logUnchangedScreenshot() {
        if (headerDiff.hasDiff) {
          final changes = [
            if (headerDiff.titleChanged) 'title',
            if (headerDiff.canonicalChanged) 'canonical URL',
            if (headerDiff.metaChanges.isNotEmpty)
              'meta tags: ${headerDiff.metaChanges.length}',
          ];
          log('$progress Metadata changed: $filename (${changes.join(', ')})');
        } else if (normalizedTargets != null || verbose) {
          log('$progress Unchanged: $filename');
        }
      }

      // A failed capture can leave behind a screenshot from an earlier run.
      if (failedMap.containsKey(filename)) {
        var w = 0;
        var h = 0;
        if (baselineFile != null) {
          final bytes = baselineFile.readAsBytesSync();
          final dims = _readPngDimensions(bytes);
          if (dims.width > 0 && dims.height > 0) {
            w = dims.width;
            h = dims.height;
          } else {
            final baselineImg = img.decodePng(bytes);
            w = baselineImg?.width ?? 0;
            h = baselineImg?.height ?? 0;
          }
        }

        entries.add(
          DiffEntry(
            id: id,
            route: parsed.route,
            viewport: parsed.viewport,
            filename: filename,
            status: DiffStatus.failed,
            diffPercentage: 100.0,
            diffPixels: w * h,
            totalPixels: w * h,
            width: w,
            height: h,
            baselineRelativePath: baselineFile != null
                ? path.join('baseline', filename)
                : null,
            baselineMetadata: bMeta,
            currentMetadata: cMeta,
            headerDiff: headerDiff,
            errorMessage: failedMap[filename],
          ),
        );
        log('$progress Capture failed: $filename');
      } else if (baselineFile == null && currentFile != null) {
        final bytes = currentFile.readAsBytesSync();
        final dims = _readPngDimensions(bytes);
        final int w;
        final int h;
        if (dims.width > 0 && dims.height > 0) {
          w = dims.width;
          h = dims.height;
        } else {
          final currentImg = img.decodePng(bytes);
          w = currentImg?.width ?? 0;
          h = currentImg?.height ?? 0;
        }

        entries.add(
          DiffEntry(
            id: id,
            route: parsed.route,
            viewport: parsed.viewport,
            filename: filename,
            status: DiffStatus.added,
            diffPercentage: 100.0,
            diffPixels: w * h,
            totalPixels: w * h,
            width: w,
            height: h,
            currentRelativePath: path.join('current', filename),
            baselineMetadata: bMeta,
            currentMetadata: cMeta,
            headerDiff: headerDiff,
          ),
        );
        log('$progress Added: $filename');
      } else if (baselineFile != null && currentFile == null) {
        final bytes = baselineFile.readAsBytesSync();
        final dims = _readPngDimensions(bytes);
        final int w;
        final int h;
        if (dims.width > 0 && dims.height > 0) {
          w = dims.width;
          h = dims.height;
        } else {
          final baselineImg = img.decodePng(bytes);
          w = baselineImg?.width ?? 0;
          h = baselineImg?.height ?? 0;
        }

        entries.add(
          DiffEntry(
            id: id,
            route: parsed.route,
            viewport: parsed.viewport,
            filename: filename,
            status: DiffStatus.removed,
            diffPercentage: 100.0,
            diffPixels: w * h,
            totalPixels: w * h,
            width: w,
            height: h,
            baselineRelativePath: path.join('baseline', filename),
            baselineMetadata: bMeta,
            currentMetadata: cMeta,
            headerDiff: headerDiff,
          ),
        );
        log('$progress Removed: $filename');
      } else if (baselineFile != null && currentFile != null) {
        final baselineBytes = baselineFile.readAsBytesSync();
        final currentBytes = currentFile.readAsBytesSync();

        // Skip decoding when the PNG files match byte for byte.
        if (baselineBytes.length == currentBytes.length &&
            _bytesEqual(baselineBytes, currentBytes)) {
          final dims = _readPngDimensions(currentBytes);
          final oldDiff = File(path.join(diffOutputDir.path, filename));
          if (oldDiff.existsSync()) {
            oldDiff.deleteSync();
          }

          entries.add(
            DiffEntry(
              id: id,
              route: parsed.route,
              viewport: parsed.viewport,
              filename: filename,
              status: DiffStatus.unchanged,
              diffPercentage: 0.0,
              diffPixels: 0,
              totalPixels: dims.width * dims.height,
              width: dims.width,
              height: dims.height,
              baselineRelativePath: path.join('baseline', filename),
              currentRelativePath: path.join('current', filename),
              baselineMetadata: bMeta,
              currentMetadata: cMeta,
              headerDiff: headerDiff,
            ),
          );

          logUnchangedScreenshot();
          continue;
        }

        // Different PNG encodings can still produce identical pixels.
        final baselineImg = img.decodePng(baselineBytes);
        final currentImg = img.decodePng(currentBytes);

        if (baselineImg == null || currentImg == null) {
          stderr.writeln(
            'Warning: Skipping $filename because PNG decoding failed.',
          );
          continue;
        }

        final diffResult = pixelDiffer.compare(baselineImg, currentImg);

        if (diffResult.hasDiff) {
          final diffPngBytes = img.encodePng(diffResult.diffImage!);
          final diffFile = File(path.join(diffOutputDir.path, filename));
          diffFile.writeAsBytesSync(diffPngBytes);

          entries.add(
            DiffEntry(
              id: id,
              route: parsed.route,
              viewport: parsed.viewport,
              filename: filename,
              status: DiffStatus.changed,
              diffPercentage: diffResult.diffPercentage,
              diffPixels: diffResult.diffPixels,
              totalPixels: diffResult.totalPixels,
              width: diffResult.diffImage!.width,
              height: diffResult.diffImage!.height,
              baselineRelativePath: path.join('baseline', filename),
              currentRelativePath: path.join('current', filename),
              diffRelativePath: path.join('diff', filename),
              boundingBox: diffResult.boundingBox,
              baselineMetadata: bMeta,
              currentMetadata: cMeta,
              headerDiff: headerDiff,
            ),
          );
          final pctStr = diffResult.diffPercentage.toStringAsFixed(2);
          log(
            '$progress Changed: $filename '
            '($pctStr%, ${diffResult.diffPixels} px)',
          );
        } else {
          final oldDiff = File(path.join(diffOutputDir.path, filename));
          if (oldDiff.existsSync()) {
            oldDiff.deleteSync();
          }

          entries.add(
            DiffEntry(
              id: id,
              route: parsed.route,
              viewport: parsed.viewport,
              filename: filename,
              status: DiffStatus.unchanged,
              diffPercentage: 0.0,
              diffPixels: 0,
              totalPixels: diffResult.totalPixels,
              width: baselineImg.width,
              height: baselineImg.height,
              baselineRelativePath: path.join('baseline', filename),
              currentRelativePath: path.join('current', filename),
              baselineMetadata: bMeta,
              currentMetadata: cMeta,
              headerDiff: headerDiff,
            ),
          );

          logUnchangedScreenshot();
        }
      }
    }

    stopwatch.stop();
    final elapsed = (stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(1);

    var allEntries = entries;
    if (normalizedTargets != null && normalizedTargets.isNotEmpty) {
      final existingEntriesMap = <String, DiffEntry>{};
      if (manifestFile.existsSync()) {
        try {
          final existingManifest = DiffManifest.loadFromFile(manifestFile);
          for (final e in existingManifest.entries) {
            existingEntriesMap[e.id] = e;
          }
        } catch (_) {}
      }

      // Retain baseline entries for routes outside this comparison.
      for (final filename in allFilenames) {
        final id = path.basenameWithoutExtension(filename);
        final parsed = parseSnapshotName(filename);
        if (normalizedTargets.contains(parsed.route)) continue;

        if (!existingEntriesMap.containsKey(id)) {
          final bFile = baselineFiles[filename];
          final cFile = currentFiles[filename];
          if (bFile != null && cFile != null) {
            final dims = _readPngDimensions(bFile.readAsBytesSync());
            existingEntriesMap[id] = DiffEntry(
              id: id,
              route: parsed.route,
              viewport: parsed.viewport,
              filename: filename,
              status: DiffStatus.unchanged,
              diffPercentage: 0.0,
              diffPixels: 0,
              totalPixels: dims.width * dims.height,
              width: dims.width,
              height: dims.height,
              baselineRelativePath: path.join('baseline', filename),
              currentRelativePath: path.join('current', filename),
            );
          } else if (bFile != null) {
            final dims = _readPngDimensions(bFile.readAsBytesSync());
            existingEntriesMap[id] = DiffEntry(
              id: id,
              route: parsed.route,
              viewport: parsed.viewport,
              filename: filename,
              status: DiffStatus.unchanged,
              diffPercentage: 0.0,
              diffPixels: 0,
              totalPixels: dims.width * dims.height,
              width: dims.width,
              height: dims.height,
              baselineRelativePath: path.join('baseline', filename),
              currentRelativePath: path.join('baseline', filename),
            );
          }
        }
      }

      final targetedIds = entries.map((e) => e.id).toSet();
      final remainingExisting = existingEntriesMap.values
          .where(
            (e) =>
                !targetedIds.contains(e.id) &&
                !normalizedTargets.contains(e.route),
          )
          .toList();
      allEntries = [...remainingExisting, ...entries];
    }

    // List the largest visual changes first within each status.
    allEntries.sort((a, b) {
      if (a.status != b.status) {
        final order = {
          DiffStatus.changed: 0,
          DiffStatus.added: 1,
          DiffStatus.removed: 2,
          DiffStatus.unchanged: 3,
        };
        return (order[a.status] ?? 4).compareTo(order[b.status] ?? 4);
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
}
