// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:path/path.dart' as path;

import '../server/content_types.dart';
import '../server/still_image.dart';

/// A local HTTP server for capturing screenshots of a site build.
///
/// To keep screenshots consistent between runs,
/// the server stops animations, hides videos, and removes external frames.
final class SnapshotServer {
  static final RegExp _noscriptFramePattern = RegExp(
    r'<noscript[^>]*>[\s\S]*?<iframe[\s\S]*?</iframe>[\s\S]*?</noscript>',
    caseSensitive: false,
  );

  static final RegExp _externalFramePattern = RegExp(
    r'''(<iframe\b[^>]*?\bsrc\s*=\s*)(["'])(?:https?:)?//[^"']*\2''',
    caseSensitive: false,
  );

  /// Styles that hide the cookie banner and videos and stop animations.
  static const String _injectedStyle =
      '<style id="__visual_diff_injected__">'
      '.glue-cookie-notification-bar,'
      '[class*="glue-cookie-notification-bar"],'
      '#glue-cookie-notification-bar-1{'
      'display:none!important;'
      'visibility:hidden!important;'
      'opacity:0!important;'
      'pointer-events:none!important'
      '}'
      // Loading progress and playback vary, so keep only the space for videos.
      'video{visibility:hidden!important}'
      '*,*::before,*::after{'
      'transition-duration:0s!important;'
      'animation-duration:0s!important;'
      'transition-delay:0s!important;'
      'animation-delay:0s!important'
      '}'
      '</style>';

  final HttpServer _server;

  /// The directory of the site build to serve.
  final Directory rootDirectory;

  SnapshotServer._(this._server, this.rootDirectory);

  /// The port that the server listens on.
  int get port => _server.port;

  /// The URL of the site root, without a trailing slash.
  String get baseUrl => 'http://127.0.0.1:$port';

  /// Starts a server for the site build in [rootDirectory].
  ///
  /// If [port] is 0, uses an available port.
  static Future<SnapshotServer> start(
    Directory rootDirectory, {
    int port = 0,
  }) async {
    final server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      port,
      shared: true,
    );
    final snapshotServer = SnapshotServer._(server, rootDirectory);
    server.listen(snapshotServer._handleRequest);
    return snapshotServer;
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final response = request.response;
    try {
      final decodedPath = Uri.decodeComponent(request.uri.path);
      if (_resolveFile(decodedPath) case final file?) {
        await _serveFile(response, file);
        return;
      }

      response.statusCode = HttpStatus.notFound;
      final notFoundFile = File(path.join(rootDirectory.path, '404.html'));
      if (notFoundFile.existsSync()) {
        await _serveFile(response, notFoundFile);
        return;
      }

      response.write('Page not found: $decodedPath');
      await response.close();
    } catch (error) {
      try {
        response.statusCode = HttpStatus.internalServerError;
        response.write('Server error: $error');
        await response.close();
      } catch (_) {}
    }
  }

  Future<void> _serveFile(HttpResponse response, File file) async {
    final contentType = contentTypeForPath(file.path);
    final isHtml = contentType == ContentType.html;
    response.headers
      ..contentType = contentType
      ..set(HttpHeaders.accessControlAllowOriginHeader, '*')
      ..set(
        HttpHeaders.cacheControlHeader,
        // Let the browser reuse static assets across routes.
        isHtml ? 'no-cache' : 'public, max-age=3600, immutable',
      );

    if (isHtml) {
      response.write(_prepareHtml(file.readAsStringSync()));
      await response.close();
    } else if (contentType.mimeType
        case 'image/gif' || 'image/png' || 'image/webp') {
      response.add(keepFirstFrame(file.readAsBytesSync()));
      await response.close();
    } else {
      await file.openRead().pipe(response);
    }
  }

  static String _prepareHtml(String html) {
    final prepared = html
        // Prevent external frames from delaying page loads in Chrome.
        .replaceAll(_noscriptFramePattern, '')
        .replaceAllMapped(
          _externalFramePattern,
          (match) => '${match[1]}${match[2]}about:blank${match[2]}',
        );

    return prepared.contains('</head>')
        ? prepared.replaceFirst('</head>', '$_injectedStyle</head>')
        : '$prepared$_injectedStyle';
  }

  File? _resolveFile(String requestPath) {
    var relative = requestPath.startsWith('/')
        ? requestPath.substring(1)
        : requestPath;

    if (relative.isEmpty) {
      relative = 'index.html';
    }

    final candidate = File(path.join(rootDirectory.path, relative));
    // Encoded separators can hide `..` segments from URI normalization.
    if (!path.isWithin(rootDirectory.path, candidate.path)) {
      return null;
    }

    // A route can map to either a directory index or an HTML file.
    return [
      candidate,
      File(path.join(candidate.path, 'index.html')),
      File('${candidate.path}.html'),
    ].where((file) => file.existsSync()).firstOrNull;
  }

  /// Stops the server, closing active connections if [force] is `true`.
  Future<void> close({bool force = false}) => _server.close(force: force);
}
