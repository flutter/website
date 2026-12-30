// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as path;

import 'content_types.dart';

/// A local HTTP server for the comparison report and its screenshots.
final class VisualDiffServer {
  static final RegExp _reportPathPattern = RegExp(
    r'^/(?:diff_manifest\.json$|(?:baseline|current|diff)/)',
  );

  final HttpServer _server;

  /// The directory that contains the report and its screenshots.
  final Directory visualDiffDirectory;

  /// The directory that contains the report viewer, if available.
  final Directory? webAppDirectory;

  VisualDiffServer._(
    this._server, {
    required this.visualDiffDirectory,
    this.webAppDirectory,
  });

  /// The port that the server listens on.
  int get port => _server.port;

  /// The URL of the report.
  String get url => 'http://127.0.0.1:$port';

  /// Starts a server for the report in [visualDiffDirectory].
  ///
  /// If [webAppDirectory] is omitted, uses [defaultWebAppDirectory].
  /// If [port] is 0, uses an available port.
  static Future<VisualDiffServer> start({
    required Directory visualDiffDirectory,
    Directory? webAppDirectory,
    int port = 0,
  }) async {
    webAppDirectory ??= await defaultWebAppDirectory();

    final server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      port,
      shared: true,
    );

    final diffServer = VisualDiffServer._(
      server,
      visualDiffDirectory: visualDiffDirectory,
      webAppDirectory: webAppDirectory,
    );
    server.listen(diffServer._handleRequest);
    return diffServer;
  }

  /// Finds the web directory of the report viewer,
  /// or returns `null` if it's unavailable.
  static Future<Directory?> defaultWebAppDirectory() async {
    try {
      final packageUri = await Isolate.resolvePackageUri(
        Uri.parse('package:visual_diff/visual_diff.dart'),
      );
      if (packageUri != null) {
        final packageDir = path.dirname(path.dirname(packageUri.toFilePath()));
        final webDir = Directory(path.join(packageDir, 'web'));
        if (webDir.existsSync()) {
          return webDir;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final response = request.response;
    try {
      final requestPath = Uri.decodeComponent(request.uri.path);
      if (_resolveFile(requestPath) case final file?) {
        response.headers
          ..contentType = contentTypeForPath(file.path)
          // Show the latest results after another comparison.
          ..set(HttpHeaders.cacheControlHeader, 'no-store');
        await file.openRead().pipe(response);
        return;
      }

      response.statusCode = HttpStatus.notFound;
      response.write('File not found: $requestPath');
      await response.close();
    } catch (error) {
      try {
        response.statusCode = HttpStatus.internalServerError;
        response.write('Server error: $error');
        await response.close();
      } catch (_) {}
    }
  }

  /// Finds the report file or viewer asset at [requestPath].
  File? _resolveFile(String requestPath) {
    if (_reportPathPattern.hasMatch(requestPath)) {
      final file = File(
        path.join(visualDiffDirectory.path, requestPath.substring(1)),
      );
      // Encoded separators can hide `..` segments from URI normalization.
      return path.isWithin(visualDiffDirectory.path, file.path) &&
              file.existsSync()
          ? file
          : null;
    }

    final webDir = webAppDirectory;
    if (webDir == null) return null;
    final appFile = _resolveWebAppFile(webDir, requestPath);
    if (appFile != null) return appFile;

    // Let the client handle paths that don't refer to assets.
    final indexFile = File(path.join(webDir.path, 'index.html'));
    return path.extension(requestPath).isEmpty && indexFile.existsSync()
        ? indexFile
        : null;
  }

  File? _resolveWebAppFile(Directory webDir, String requestPath) {
    var relative = requestPath.startsWith('/')
        ? requestPath.substring(1)
        : requestPath;

    if (relative.isEmpty) {
      relative = 'index.html';
    }

    final file = File(path.join(webDir.path, relative));
    // Encoded separators can hide `..` segments from URI normalization.
    if (!path.isWithin(webDir.path, file.path)) {
      return null;
    }

    if (file.existsSync()) {
      return file;
    }

    final htmlFile = File('${file.path}.html');
    if (htmlFile.existsSync()) {
      return htmlFile;
    }

    return null;
  }

  /// Opens the report at [url] in the default browser.
  static Future<void> openInBrowser(String url) async {
    print('Opening the report in your browser...');
    if (Platform.isMacOS) {
      await Process.run('open', [url]);
    } else if (Platform.isLinux) {
      await Process.run('xdg-open', [url]);
    } else if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', url]);
    }
  }

  /// Stops the server, closing active connections if [force] is `true`.
  Future<void> close({bool force = false}) => _server.close(force: force);
}
