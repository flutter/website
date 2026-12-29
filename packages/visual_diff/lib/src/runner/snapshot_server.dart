// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:path/path.dart' as path;

/// A local HTTP server for capturing screenshots of a site build.
final class SnapshotServer {
  final HttpServer _server;
  final Directory rootDirectory;

  SnapshotServer._(this._server, this.rootDirectory);

  int get port => _server.port;
  String get baseUrl => 'http://127.0.0.1:$port';

  /// Starts serving files from [rootDirectory].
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
    snapshotServer._listen();
    return snapshotServer;
  }

  void _listen() {
    _server.listen((HttpRequest request) async {
      try {
        final decodedPath = Uri.decodeComponent(request.uri.path);
        final file = _resolveFile(decodedPath);

        if (file != null && file.existsSync()) {
          final mimeType = _resolveContentType(file.path);
          request.response.headers.contentType = mimeType;
          final isHtml =
              file.path.endsWith('.html') || file.path.endsWith('.htm');
          if (isHtml) {
            request.response.headers.set(
              HttpHeaders.cacheControlHeader,
              'no-cache',
            );
            request.response.headers.add(
              HttpHeaders.accessControlAllowOriginHeader,
              '*',
            );
            final content = file.readAsStringSync();
            // Prevent external frames from delaying page loads in Chrome.
            var sanitized = content.replaceAll(
              RegExp(
                r'<noscript[^>]*>[\s\S]*?<iframe[\s\S]*?</iframe>[\s\S]*?</noscript>',
                caseSensitive: false,
              ),
              '',
            );
            sanitized = sanitized.replaceAllMapped(
              RegExp(
                r'''(<iframe\b[^>]*?\bsrc\s*=\s*)(["'])(?:https?:)?//[^"']*\2''',
                caseSensitive: false,
              ),
              (m) => '${m[1]}${m[2]}about:blank${m[2]}',
            );

            const injectedStyle =
                '<style id="__visual_diff_injected__">'
                '.glue-cookie-notification-bar,'
                '[class*="glue-cookie-notification-bar"],'
                '#glue-cookie-notification-bar-1{'
                'display:none!important;'
                'visibility:hidden!important;'
                'opacity:0!important;'
                'pointer-events:none!important'
                '}'
                '*,*::before,*::after{'
                'transition-duration:0s!important;'
                'animation-duration:0s!important;'
                'transition-delay:0s!important;'
                'animation-delay:0s!important'
                '}'
                '</style>';

            final modified = sanitized.contains('</head>')
                ? sanitized.replaceFirst('</head>', '$injectedStyle</head>')
                : '$sanitized$injectedStyle';
            request.response.write(modified);
            await request.response.close();
            return;
          } else {
            // Let the browser reuse static assets across routes.
            request.response.headers.set(
              HttpHeaders.cacheControlHeader,
              'public, max-age=3600, immutable',
            );
            request.response.headers.add(
              HttpHeaders.accessControlAllowOriginHeader,
              '*',
            );
            await file.openRead().pipe(request.response);
            return;
          }
        }

        final notFoundFile = File(path.join(rootDirectory.path, '404.html'));
        if (notFoundFile.existsSync()) {
          request.response.statusCode = HttpStatus.notFound;
          request.response.headers.contentType = ContentType.html;
          await notFoundFile.openRead().pipe(request.response);
          return;
        }

        request.response.statusCode = HttpStatus.notFound;
        request.response.write('Page not found: $decodedPath');
        await request.response.close();
      } catch (error) {
        try {
          request.response.statusCode = HttpStatus.internalServerError;
          request.response.write('Server error: $error');
          await request.response.close();
        } catch (_) {}
      }
    });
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

    if (candidate.existsSync()) {
      return candidate;
    }

    // A route can map to either a directory index or an HTML file.
    final indexCandidate = File(
      path.join(rootDirectory.path, relative, 'index.html'),
    );
    if (indexCandidate.existsSync()) {
      return indexCandidate;
    }

    final htmlCandidate = File('${candidate.path}.html');
    if (htmlCandidate.existsSync()) {
      return htmlCandidate;
    }

    return null;
  }

  ContentType _resolveContentType(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    return _mimeTypes[extension] ?? ContentType.binary;
  }

  static final Map<String, ContentType> _mimeTypes = {
    '.html': ContentType.html,
    '.css': ContentType('text', 'css', charset: 'utf-8'),
    '.js': ContentType('application', 'javascript', charset: 'utf-8'),
    '.json': ContentType.json,
    '.png': ContentType('image', 'png'),
    '.jpg': ContentType('image', 'jpeg'),
    '.jpeg': ContentType('image', 'jpeg'),
    '.svg': ContentType('image', 'svg+xml'),
    '.webp': ContentType('image', 'webp'),
    '.ico': ContentType('image', 'x-icon'),
    '.woff': ContentType('font', 'woff'),
    '.woff2': ContentType('font', 'woff2'),
    '.ttf': ContentType('font', 'ttf'),
  };

  /// Closes the static server.
  Future<void> close({bool force = false}) => _server.close(force: force);
}
