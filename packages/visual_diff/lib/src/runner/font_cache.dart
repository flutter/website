// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;

/// A cached HTTP response for a font file or stylesheet.
final class CachedFontResponse {
  /// The HTTP status code.
  final int status;

  /// The value of the `Content-Type` header, if present.
  final String? contentType;

  /// The response headers, keyed by name.
  final Map<String, String> headers;

  /// The contents of the response body.
  final Uint8List bodyBytes;

  /// Creates a cached response with the specified contents.
  const CachedFontResponse({
    required this.status,
    required this.contentType,
    required this.headers,
    required this.bodyBytes,
  });
}

/// A cache for Google Fonts and Material Symbols.
///
/// The cache shares responses across pages in memory.
/// Set [cacheDirectory] to reuse fonts across runs.
final class FontCache {
  /// The Chrome user agent to send if a request doesn't specify one.
  static const String defaultChromeUserAgent =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
      'AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/130.0.0.0 Safari/537.36';

  /// The URLs of the stylesheets that [prewarm] caches by default.
  static const List<String> defaultKnownFontUrls = [
    'https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:opsz,wght,FILL,GRAD@24,400,0..1,0',
    'https://fonts.googleapis.com/css2?family=Material+Symbols+Rounded:opsz,wght,FILL,GRAD@20..48,400,0..1,0&display=block',
    'https://fonts.googleapis.com/css2?family=Google+Sans+Flex:opsz,wght@6..72,400..700&family=Google+Sans+Code:ital,wght@0,400..700;1,400..700&display=swap',
    'https://fonts.googleapis.com/css2?family=Google+Sans+Flex:opsz,wght@6..120,400..700&family=Google+Sans+Code:ital,wght@0,400..700;1,400..700&display=swap',
  ];

  static final RegExp _fontUrlPattern = RegExp(
    r'url\((https://fonts\.gstatic\.com/[^)]+)\)',
  );

  /// The directory that stores responses,
  /// or `null` to keep them only in memory.
  final Directory? cacheDirectory;

  final HttpClient _client = HttpClient();
  final Map<String, CachedFontResponse> _memoryCache = {};
  final Map<String, Future<CachedFontResponse?>> _inFlight = {};

  /// Creates a cache that stores responses in [cacheDirectory], if specified.
  FontCache({this.cacheDirectory}) {
    if (cacheDirectory case final dir?) {
      try {
        dir.createSync(recursive: true);
      } catch (_) {}
    }
  }

  /// The default font cache in the system's temporary directory.
  static Directory defaultCacheDirectory() {
    return Directory(
      path.join(Directory.systemTemp.path, 'visual_diff_font_cache'),
    );
  }

  /// Whether [url] uses a host that can serve Google Fonts.
  static bool isFontUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    return host == 'fonts.googleapis.com' ||
        host == 'fonts.gstatic.com' ||
        host.endsWith('.gstatic.com') ||
        host.endsWith('.googleapis.com');
  }

  /// Caches the stylesheets at [cssUrls] and the fonts they reference.
  Future<void> prewarm([List<String> cssUrls = defaultKnownFontUrls]) async {
    final cssResponses = await cssUrls.map(getOrFetch).wait;

    final fontBinaryUrls = <String>{};
    for (final response in cssResponses.nonNulls) {
      final cssText = utf8.decode(response.bodyBytes, allowMalformed: true);
      for (final match in _fontUrlPattern.allMatches(cssText)) {
        if (match[1] case final fontUrl?) {
          fontBinaryUrls.add(fontUrl);
        }
      }
    }

    await fontBinaryUrls.map(getOrFetch).wait;
  }

  /// Gets the response for [url] from the cache or the network.
  ///
  /// Caches only successful responses and returns `null` if the request fails.
  Future<CachedFontResponse?> getOrFetch(
    String url, {
    Map<String, String>? requestHeaders,
  }) async {
    if (_memoryCache[url] case final cached?) {
      return cached;
    }

    if (_readFromDisk(url) case final diskCached?) {
      _memoryCache[url] = diskCached;
      return diskCached;
    }

    // Share a pending request across pages that use the same font.
    return await (_inFlight[url] ??= _fetchAndCache(url, requestHeaders));
  }

  Future<CachedFontResponse?> _fetchAndCache(
    String url,
    Map<String, String>? requestHeaders,
  ) async {
    try {
      final fetched = await _fetchFromNetwork(url, requestHeaders);
      // Retry failed responses instead of saving them for later runs.
      if (fetched != null && fetched.status == HttpStatus.ok) {
        _memoryCache[url] = fetched;
        _writeToDisk(url, fetched);
      }
      return fetched;
    } finally {
      unawaited(_inFlight.remove(url));
    }
  }

  Future<CachedFontResponse?> _fetchFromNetwork(
    String url,
    Map<String, String>? requestHeaders,
  ) async {
    try {
      final uri = Uri.parse(url);
      final request = await _client.getUrl(uri);

      // Request WOFF2 fonts by sending a Chrome user agent.
      final userAgent =
          requestHeaders?['user-agent'] ??
          requestHeaders?['User-Agent'] ??
          defaultChromeUserAgent;
      request.headers.set(HttpHeaders.userAgentHeader, userAgent);

      if (requestHeaders != null) {
        const excludedHeaders = {
          HttpHeaders.hostHeader,
          HttpHeaders.userAgentHeader,
          HttpHeaders.contentLengthHeader,
        };
        for (final MapEntry(:key, :value) in requestHeaders.entries) {
          if (!excludedHeaders.contains(key.toLowerCase())) {
            request.headers.add(key, value);
          }
        }
      }

      final response = await request.close();
      final bodyBytes = await _readBytes(response);

      final headers = <String, String>{};
      response.headers.forEach((name, values) {
        headers[name] = values.join(', ');
      });

      // Allow pages on the local server to load the cached font.
      headers[HttpHeaders.accessControlAllowOriginHeader] = '*';

      return CachedFontResponse(
        status: response.statusCode,
        contentType: response.headers.contentType?.toString(),
        headers: headers,
        bodyBytes: bodyBytes,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List> _readBytes(HttpClientResponse response) async {
    final builder = BytesBuilder(copy: false);
    await response.forEach(builder.add);
    return builder.takeBytes();
  }

  String _cacheKey(String url) {
    return md5.convert(utf8.encode(url)).toString();
  }

  CachedFontResponse? _readFromDisk(String url) {
    try {
      final dir = cacheDirectory;
      if (dir == null || !dir.existsSync()) return null;

      final key = _cacheKey(url);
      final metaFile = File(path.join(dir.path, '$key.json'));
      final binFile = File(path.join(dir.path, '$key.bin'));

      if (!metaFile.existsSync() || !binFile.existsSync()) return null;

      final metaJson =
          jsonDecode(metaFile.readAsStringSync()) as Map<String, Object?>;
      final status = metaJson['status'] as int? ?? HttpStatus.ok;
      if (status != HttpStatus.ok) return null;
      final contentType = metaJson['contentType'] as String?;
      final rawHeaders = metaJson['headers'] as Map<String, Object?>? ?? {};
      final headers = rawHeaders.map((k, v) => MapEntry(k, v.toString()));
      final bodyBytes = binFile.readAsBytesSync();

      return CachedFontResponse(
        status: status,
        contentType: contentType,
        headers: headers,
        bodyBytes: bodyBytes,
      );
    } catch (_) {
      return null;
    }
  }

  void _writeToDisk(String url, CachedFontResponse response) {
    try {
      final dir = cacheDirectory;
      if (dir == null) return;
      dir.createSync(recursive: true);

      final key = _cacheKey(url);
      final metaFile = File(path.join(dir.path, '$key.json'));
      final binFile = File(path.join(dir.path, '$key.bin'));

      final metaJson = {
        'url': url,
        'status': response.status,
        'contentType': response.contentType,
        'headers': response.headers,
      };
      metaFile.writeAsStringSync(jsonEncode(metaJson));
      binFile.writeAsBytesSync(response.bodyBytes);
    } catch (_) {}
  }

  /// Closes the underlying HTTP client.
  void close() {
    _client.close();
  }

  /// Downloads any missing TrueType fonts for Material Symbols.
  ///
  /// Returns the directory to pass to Obscura's `--font-dir` option,
  /// or `null` if the directory couldn't be created.
  Future<Directory?> ensureTtfFonts() async {
    final baseDir = cacheDirectory ?? defaultCacheDirectory();
    final ttfDir = Directory(path.join(baseDir.path, 'ttf'));
    try {
      ttfDir.createSync(recursive: true);
    } catch (_) {}

    const ttfSources = {
      'MaterialSymbolsOutlined.ttf':
          'https://raw.githubusercontent.com/google/material-design-icons/'
          'master/variablefont/'
          'MaterialSymbolsOutlined%5BFILL%2CGRAD%2Copsz%2Cwght%5D.ttf',
      'MaterialSymbolsRounded.ttf':
          'https://raw.githubusercontent.com/google/material-design-icons/'
          'master/variablefont/'
          'MaterialSymbolsRounded%5BFILL%2CGRAD%2Copsz%2Cwght%5D.ttf',
    };

    await [
      for (final MapEntry(key: fileName, value: url) in ttfSources.entries)
        _downloadTtfFont(url, File(path.join(ttfDir.path, fileName))),
    ].wait;

    return ttfDir.existsSync() ? ttfDir : null;
  }

  /// Downloads the font at [url] to [file] unless it already exists.
  Future<void> _downloadTtfFont(String url, File file) async {
    // Replace files that are too small to be complete fonts.
    if (file.existsSync() && file.lengthSync() >= 1000) return;

    try {
      final request = await _client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode == HttpStatus.ok) {
        final bytes = await _readBytes(response);
        if (bytes.length > 1000) {
          await file.writeAsBytes(bytes);
        }
      }
    } catch (_) {}
  }
}
