// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;

/// Hashes of page HTML and site CSS used to identify reusable screenshots.
final class SiteContentHashes {
  /// The hash of the content in each screenshot, keyed by filename.
  final Map<String, String> snapshotHashes;

  /// Creates a set of hashes for the specified screenshots.
  const SiteContentHashes({required this.snapshotHashes});

  /// Converts these hashes to a JSON-encodable map.
  Map<String, Object?> toJson() => {'snapshots': snapshotHashes};

  /// Creates a set of hashes from [json] in the format produced by [toJson].
  factory SiteContentHashes.fromJson(Map<String, Object?> json) {
    final snapshots = json['snapshots'] as Map<String, Object?>? ?? {};
    return SiteContentHashes(
      snapshotHashes: snapshots.map((k, v) => MapEntry(k, v.toString())),
    );
  }

  /// Loads hashes from [file], or returns `null` if it's missing or invalid.
  static SiteContentHashes? loadFromFile(File file) {
    if (!file.existsSync()) return null;
    try {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      return SiteContentHashes.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  /// Saves these hashes as JSON to [file].
  void saveToFile(File file) {
    file.parent.createSync(recursive: true);
    const encoder = JsonEncoder.withIndent('  ');
    file.writeAsStringSync(encoder.convert(toJson()));
  }

  /// The file in [directory] that stores the hashes of its screenshots.
  static File fileIn(Directory directory) =>
      File(path.join(directory.path, 'content_hashes.json'));

  /// Copies the hashes of the screenshots named [filenames]
  /// from one directory to another.
  ///
  /// If [from] doesn't have a hash for a screenshot,
  /// removes the existing hash from [to].
  static void copyHashes(
    Iterable<String> filenames, {
    required Directory from,
    required Directory to,
  }) {
    final source = loadFromFile(fileIn(from))?.snapshotHashes ?? const {};
    final hashes = {...?loadFromFile(fileIn(to))?.snapshotHashes};
    for (final filename in filenames) {
      if (source[filename] case final hash?) {
        hashes[filename] = hash;
      } else {
        hashes.remove(filename);
      }
    }
    SiteContentHashes(snapshotHashes: hashes).saveToFile(fileIn(to));
  }

  /// Computes a hash of the HTML for [route] in [buildDir] and the site's CSS.
  ///
  /// To avoid reading the CSS for every page,
  /// pass the result of [computeGlobalAssetsHash] as [globalAssetsHash].
  /// Returns `null` if the build has no readable HTML file for [route].
  static String? computePageHash(
    Directory buildDir,
    String route, {
    required String globalAssetsHash,
  }) {
    final htmlFile = resolveRouteHtmlFile(buildDir, route);
    if (htmlFile == null) return null;
    final htmlHash = tryComputeFileHash(htmlFile);
    if (htmlHash == null) return null;
    return md5.convert(utf8.encode('$globalAssetsHash:$htmlHash')).toString();
  }

  /// Computes a single MD5 hash of the CSS paths and contents in [buildDir].
  ///
  /// The hash excludes JavaScript bundles because their generated contents
  /// can vary between builds of the same source.
  /// Returns an empty string if [buildDir] has no CSS files.
  static String computeGlobalAssetsHash(Directory buildDir) {
    if (!buildDir.existsSync()) return '';

    final assetFiles = <String, File>{};
    void scanCss(Directory dir) {
      final List<FileSystemEntity> entities;
      try {
        if (!dir.existsSync()) return;
        entities = dir.listSync(followLinks: false);
      } on FileSystemException {
        return;
      }
      for (final entity in entities) {
        if (entity is File) {
          final ext = path.extension(entity.path).toLowerCase();
          if (ext == '.css') {
            final relPath = path.relative(entity.path, from: buildDir.path);
            final normalizedPath = path.split(relPath).join('/');
            assetFiles[normalizedPath] = entity;
          }
        } else if (entity is Directory) {
          final base = path.basename(entity.path);
          if (!base.startsWith('.')) {
            scanCss(entity);
          }
        }
      }
    }

    scanCss(buildDir);

    if (assetFiles.isEmpty) return '';

    final sortedKeys = assetFiles.keys.toList()..sort();
    final builder = BytesBuilder();

    for (final key in sortedKeys) {
      builder.add(utf8.encode('$key:'));
      try {
        final bytes = assetFiles[key]!.readAsBytesSync();
        builder.add(bytes);
      } on FileSystemException {
        // Leave out the contents of files that can't be read.
      }
      builder.add(utf8.encode(';'));
    }

    return md5.convert(builder.toBytes()).toString();
  }

  /// Finds the HTML file for [route] in [buildDir],
  /// or returns `null` if it doesn't exist.
  static File? resolveRouteHtmlFile(Directory buildDir, String route) {
    var rel = route.trim();
    if (rel.startsWith('/')) {
      rel = rel.substring(1);
    }
    if (rel.endsWith('/')) {
      rel = rel.substring(0, rel.length - 1);
    }

    if (rel.isEmpty) {
      final rootFile = File(path.join(buildDir.path, 'index.html'));
      return rootFile.existsSync() ? rootFile : null;
    }

    final dirCandidate = File(path.join(buildDir.path, rel, 'index.html'));
    if (dirCandidate.existsSync()) {
      return dirCandidate;
    }

    final fileCandidate = File(path.join(buildDir.path, '$rel.html'));
    if (fileCandidate.existsSync()) {
      return fileCandidate;
    }

    return null;
  }

  /// Computes the MD5 hash of [file], or returns `null` if it's unavailable.
  ///
  /// Retries read errors up to twice in case the build is writing the file.
  static String? tryComputeFileHash(File file) {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        if (!file.existsSync()) return null;
        final bytes = file.readAsBytesSync();
        return md5.convert(bytes).toString();
      } on FileSystemException {
        sleep(const Duration(milliseconds: 15));
      }
    }
    return null;
  }
}
