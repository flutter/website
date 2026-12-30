// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as path;

import '../routes.dart';
import 'content_hasher.dart';
import 'visual_diff_config.dart';

/// Finds routes in [buildDirectory], or uses [explicitRoutes] if provided.
///
/// Explicit routes bypass [config] but still respect [filter] and [limit].
/// Setting [disableLimits] skips only the sampling limits in [config].
List<String> discoverRoutes(
  Directory buildDirectory, {
  List<String>? explicitRoutes,
  RegExp? filter,
  int? limit,
  VisualDiffConfig? config,
  bool disableLimits = false,
}) {
  final isExplicit = explicitRoutes != null && explicitRoutes.isNotEmpty;
  final routes = isExplicit
      ? explicitRoutes.map(normalizeRoute).toSet()
      : _findBuiltRoutes(buildDirectory);

  var selectedRoutes = routes.toList()..sort();
  if (filter != null) {
    selectedRoutes = selectedRoutes.where(filter.hasMatch).toList();
  }
  if (config != null && !isExplicit) {
    selectedRoutes = config.filterRoutes(
      allRoutes: selectedRoutes,
      disableLimits: disableLimits,
    );
  }
  if (limit != null && limit > 0 && selectedRoutes.length > limit) {
    selectedRoutes = selectedRoutes.sublist(0, limit);
  }
  return selectedRoutes;
}

/// Finds the route of each HTML file in [buildDirectory].
Set<String> _findBuiltRoutes(Directory buildDirectory) {
  final routes = <String>{};
  final normalizedBuildPath = path.normalize(buildDirectory.path);

  _safeScanHtmlFiles(buildDirectory, (file) {
    final relativePath = path.relative(
      file.path,
      from: normalizedBuildPath,
    );
    final normalized = path.split(relativePath).join('/');

    // Ignore hidden files and directories.
    if (normalized.startsWith('.') || normalized.contains('/.')) {
      return;
    }

    if (normalized == 'index.html') {
      routes.add('/');
    } else if (normalized.endsWith('/index.html')) {
      final routePath = normalized.substring(
        0,
        normalized.length - '/index.html'.length,
      );
      routes.add('/$routePath');
    } else {
      final routePath = normalized.substring(
        0,
        normalized.length - '.html'.length,
      );
      routes.add('/$routePath');
    }
  });

  return routes;
}

void _safeScanHtmlFiles(Directory dir, void Function(File file) onFile) {
  final List<FileSystemEntity> entities;
  try {
    if (!dir.existsSync()) return;
    entities = dir.listSync(followLinks: false);
  } on FileSystemException {
    return;
  }
  for (final entity in entities) {
    if (entity is File) {
      if (entity.path.endsWith('.html')) {
        onFile(entity);
      }
    } else if (entity is Directory) {
      final base = path.basename(entity.path);
      if (!base.startsWith('.')) {
        _safeScanHtmlFiles(entity, onFile);
      }
    }
  }
}

/// Emits routes as the build writes HTML files to [buildDirectory].
///
/// When [buildFuture] completes, the stream emits any remaining routes.
/// The emitted routes match the result of [discoverRoutes] for the full build.
Stream<String> watchBuildRoutes(
  Directory buildDirectory, {
  required Future<int> buildFuture,
  List<String>? explicitRoutes,
  RegExp? filter,
  int? limit,
  VisualDiffConfig? config,
  bool disableLimits = false,
}) async* {
  var buildDone = false;
  buildFuture.whenComplete(() => buildDone = true).ignore();

  // The first index.html indicates that the build has started writing pages.
  final indexFile = File(path.join(buildDirectory.path, 'index.html'));
  while (!buildDone && !indexFile.existsSync()) {
    await Future.pause(const Duration(milliseconds: 100));
  }

  List<String> findRoutes() => discoverRoutes(
    buildDirectory,
    explicitRoutes: explicitRoutes,
    filter: filter,
    limit: limit,
    config: config,
    disableLimits: disableLimits,
  );

  final hasExplicitRoutes = explicitRoutes != null && explicitRoutes.isNotEmpty;
  final hasLimit = limit != null && limit > 0;

  // Limits select from all pages, so defer the routes they apply to
  // until the build finishes writing pages.
  bool isReady(String route) {
    if (hasExplicitRoutes) {
      return SiteContentHashes.resolveRouteHtmlFile(buildDirectory, route) !=
          null;
    }
    return !hasLimit &&
        (disableLimits || config == null || !config.isSampled(route));
  }

  // Start captures while the build continues to write pages.
  final emittedRoutes = <String>{};
  while (!buildDone) {
    for (final route in findRoutes()) {
      if (!emittedRoutes.contains(route) && isReady(route)) {
        emittedRoutes.add(route);
        yield route;
      }
    }
    await Future.pause(const Duration(milliseconds: 100));
  }

  // Include explicit paths even if the build produced no HTML for them.
  for (final route in findRoutes()) {
    if (emittedRoutes.add(route)) {
      yield route;
    }
  }
}
