// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'snapshot_viewport.dart';

/// A Chrome DevTools Protocol (CDP) session with an [ObscuraDaemon].
final class ObscuraSession {
  final WebSocket _ws;
  String? _sessionId;
  final Map<int, Completer<Map<String, Object?>>> _pending = {};
  int _nextId = 1;

  ObscuraSession._(this._ws) {
    _ws.listen(
      (Object? data) {
        try {
          final json = jsonDecode(data as String) as Map<String, Object?>;
          _pending.remove(json['id'])?.complete(json);
        } catch (_) {}
      },
      onDone: () => _failPending(_connectionClosedError()),
      onError: _failPending,
    );
  }

  static StateError _connectionClosedError() =>
      StateError('The WebSocket connection closed unexpectedly.');

  void _failPending(Object error) {
    for (final completer in _pending.values) {
      completer.completeError(error);
    }
    _pending.clear();
  }

  /// The CDP session ID for the attached page.
  String? get sessionId => _sessionId;

  /// Opens a session for a new page over [ws].
  static Future<ObscuraSession> connect(
    WebSocket ws, {
    bool disableJavaScript = true,
  }) async {
    final session = ObscuraSession._(ws);
    try {
      await session._initTarget(disableJavaScript: disableJavaScript);
    } catch (_) {
      await session.close();
      rethrow;
    }
    return session;
  }

  Future<void> _initTarget({required bool disableJavaScript}) async {
    final createRes = await send(
      'Target.createTarget',
      {'url': 'about:blank'},
      false,
    );
    final targetId = switch (createRes) {
      {'result': {'targetId': final String targetId}} => targetId,
      _ => throw StateError('Could not create an Obscura page: $createRes'),
    };

    final attachRes = await send(
      'Target.attachToTarget',
      {'targetId': targetId, 'flatten': true},
      false,
    );
    _sessionId = switch (attachRes) {
      {'result': {'sessionId': final String sessionId}} => sessionId,
      _ => throw StateError(
        'Could not attach to target $targetId: $attachRes',
      ),
    };

    if (disableJavaScript) {
      await send(
        'Emulation.setScriptExecutionDisabled',
        {'value': true},
      );
    }
  }

  /// Sends the CDP command [method] and returns its response.
  ///
  /// To send a command to the browser instead of the attached page,
  /// set [attachSession] to `false`.
  /// Throws a [TimeoutException] if no response arrives within [timeout].
  Future<Map<String, Object?>> send(
    String method, [
    Map<String, Object?>? params,
    bool attachSession = true,
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    // A closed WebSocket ignores new messages instead of reporting an error.
    if (_ws.readyState != WebSocket.open) throw _connectionClosedError();

    final id = _nextId++;
    final completer = Completer<Map<String, Object?>>();
    _pending[id] = completer;

    final payload = jsonEncode({
      'id': id,
      'method': method,
      'params': ?params,
      if (attachSession) 'sessionId': ?_sessionId,
    });
    _ws.add(payload);

    return await completer.future.timeout(
      timeout,
      onTimeout: () {
        _pending.remove(id);
        throw TimeoutException(
          'Timed out after ${timeout.inSeconds} s waiting for "$method".',
          timeout,
        );
      },
    );
  }

  /// Navigates the attached page to [url].
  Future<void> navigate(
    String url, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    await send('Page.navigate', {'url': url}, true, timeout);
  }

  /// Captures a PNG for [viewport] with a height limit of [maxHeight] pixels.
  ///
  /// Set [maxHeight] to zero to omit the height limit.
  Future<Uint8List> captureViewportSnapshot({
    required SnapshotViewport viewport,
    int maxHeight = 4500,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    await send(
      'Emulation.setDeviceMetricsOverride',
      {
        'width': viewport.width,
        'height': viewport.height,
        'deviceScaleFactor': viewport.deviceScaleFactor,
        'mobile': viewport.isMobile,
      },
      true,
      timeout,
    );

    var captureHeight = viewport.height;
    if (maxHeight > 0) {
      try {
        final metricsRes = await send(
          'Page.getLayoutMetrics',
          null,
          true,
          timeout,
        );
        if (metricsRes
            case {
              'result': {'cssContentSize': {'height': final num height}},
            }
            when height.round() > 0) {
          captureHeight = min(height.round(), maxHeight);
        }
      } catch (_) {}
    }

    final shotRes = await send(
      'Page.captureScreenshot',
      {
        'format': 'png',
        if (maxHeight > 0 && captureHeight > 0)
          'clip': {
            'x': 0,
            'y': 0,
            'width': viewport.width,
            'height': captureHeight,
            'scale': 1,
          },
        'captureBeyondViewport': true,
      },
      true,
      timeout,
    );

    return switch (shotRes) {
      {'result': {'data': final String data}} when data.isNotEmpty =>
        base64Decode(data),
      _ => throw StateError(
        'Page.captureScreenshot returned no data: $shotRes',
      ),
    };
  }

  /// Closes this session's WebSocket.
  Future<void> close() async {
    try {
      await _ws.close();
    } catch (_) {}
  }
}

/// An `obscura serve` process that accepts CDP commands over WebSockets.
final class ObscuraDaemon {
  final Process _process;

  /// The port that the server listens on.
  final int port;

  ObscuraDaemon._(this._process, this.port);

  /// Starts Obscura and waits for it to accept connections.
  ///
  /// If [customPort] is omitted, the server uses an available local port.
  /// Set [workers] above 1 to run multiple CDP workers in parallel.
  static Future<ObscuraDaemon> start({
    String obscuraBin = 'obscura',
    int? customPort,
    Directory? fontDirectory,
    int workers = 1,
  }) async {
    final int port;
    if (customPort != null) {
      port = customPort;
    } else {
      final tempSocket = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      port = tempSocket.port;
      await tempSocket.close();
    }

    final process = await Process.start(
      obscuraBin,
      [
        'serve',
        '--port',
        '$port',
        if (workers > 1) ...['--workers', '$workers'],
        '--allow-private-network',
        '--quiet',
        if (fontDirectory != null && fontDirectory.existsSync()) ...[
          '--font-dir',
          fontDirectory.path,
        ],
      ],
      environment: {
        'OBSCURA_ALLOW_PRIVATE_NETWORK': '1',
      },
    );

    // Drain both pipes so full buffers don't block the Obscura process.
    unawaited(process.stdout.drain<void>());
    unawaited(process.stderr.drain<void>());

    int? exitCode;
    unawaited(process.exitCode.then((code) => exitCode = code));

    // Wait until the CDP server is listening.
    final client = HttpClient();
    final versionUri = Uri.parse('http://127.0.0.1:$port/json/version');
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    try {
      while (DateTime.now().isBefore(deadline)) {
        if (exitCode case final code?) {
          throw StateError('"obscura serve" stopped with exit code $code.');
        }
        try {
          final request = await client.getUrl(versionUri);
          final response = await request.close();
          await response.drain<void>();
          if (response.statusCode == HttpStatus.ok) {
            return ObscuraDaemon._(process, port);
          }
        } on IOException {
          // The server isn't listening yet.
        }
        await Future.pause(const Duration(milliseconds: 50));
      }
    } finally {
      client.close(force: true);
    }

    process.kill();
    throw StateError(
      'Timed out waiting for "obscura serve" to start on port $port.',
    );
  }

  /// Opens a session with its own WebSocket so workers can run independently.
  Future<ObscuraSession> createWorkerSession({
    bool disableJavaScript = true,
  }) async {
    final ws = await WebSocket.connect('ws://127.0.0.1:$port/devtools/browser');
    return await ObscuraSession.connect(
      ws,
      disableJavaScript: disableJavaScript,
    );
  }

  /// Terminates the `obscura serve` process.
  void close() {
    _process.kill();
  }
}
