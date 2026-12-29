// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:path/path.dart' as path;

/// Trims [rawRoute], adds a missing leading slash,
/// and removes a trailing slash.
String normalizeRoute(String rawRoute) {
  var route = rawRoute.trim();
  if (!route.startsWith('/')) {
    route = '/$route';
  }
  if (route.length > 1 && route.endsWith('/')) {
    route = route.substring(0, route.length - 1);
  }
  return route;
}

/// The PNG filename for [route] at [viewportName].
String snapshotFileName(String route, String viewportName) {
  final cleanRoute = route == '/'
      ? '__root__'
      : route.replaceAll(RegExp(r'^/|/$'), '');
  final safeName = cleanRoute.replaceAll('/', '__');
  return '$safeName@$viewportName.png';
}

/// Extracts the route and viewport from a screenshot [filename].
///
/// For example, `reference__flutter-cli@desktop.png` represents
/// the `/reference/flutter-cli` route at the `desktop` viewport.
({String route, String viewport}) parseSnapshotName(String filename) {
  final base = path.basenameWithoutExtension(filename);
  final atIndex = base.lastIndexOf('@');
  final (routeKey, viewport) = atIndex == -1
      ? (base, 'desktop')
      : (base.substring(0, atIndex), base.substring(atIndex + 1));

  final route = switch (routeKey) {
    '__root__' => '/',
    _ when routeKey.startsWith('/') => routeKey,
    _ => '/${routeKey.replaceAll('__', '/')}',
  };

  return (route: route, viewport: viewport);
}
