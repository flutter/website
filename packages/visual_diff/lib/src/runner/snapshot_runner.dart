// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:async/async.dart';
import 'package:puppeteer/puppeteer.dart';

import '../models/header_metadata.dart';
import 'content_hasher.dart';
import 'font_cache.dart';
import 'header_extractor.dart';
import 'obscura_daemon.dart';
import 'snapshot_backend.dart';
import 'snapshot_recorder.dart';
import 'snapshot_server.dart';
import 'snapshot_viewport.dart';

/// A screenshot runner for headless Chrome and Obscura.
final class SnapshotRunner {
  /// The browser to capture screenshots with.
  final SnapshotBackend backend;

  /// The path to the Chrome executable, or `null` to find one automatically.
  final String? customChromePath;

  /// The path to the Obscura executable, or `null` to find it on the `PATH`.
  final String? customObscuraPath;

  /// The number of parallel capture workers, limited to between 1 and 16.
  final int concurrency;

  /// The maximum screenshot height in pixels, or 0 for no limit.
  final int maxHeight;

  /// Whether to disable JavaScript on the captured pages.
  final bool disableJavaScript;

  /// The cache of fonts for the captured pages.
  final FontCache fontCache;

  /// Creates a runner with the specified capture settings.
  ///
  /// If [fontCache] is omitted, creates one that uses [fontCacheDirectory]
  /// or the default cache directory.
  SnapshotRunner({
    this.backend = .chrome,
    this.customChromePath,
    this.customObscuraPath,
    this.concurrency = 6,
    this.maxHeight = 4500,
    this.disableJavaScript = true,
    FontCache? fontCache,
    Directory? fontCacheDirectory,
  }) : fontCache =
           fontCache ??
           FontCache(
             cacheDirectory:
                 fontCacheDirectory ?? FontCache.defaultCacheDirectory(),
           );

  /// Saves screenshots of [routes] to [outputDirectory].
  ///
  /// Returns the number of screenshots saved, including reused screenshots.
  Future<int> captureSnapshots({
    required SnapshotServer server,
    required List<String> routes,
    required Directory outputDirectory,
    List<SnapshotViewport> viewports = SnapshotViewport.all,
    Directory? buildDirectory,
    Directory? baselineDirectory,
    SiteContentHashes? baselineHashes,
    Map<String, HeaderMetadata>? baselineMetadata,
    void Function(String message)? onProgress,
    void Function(String filename)? onSaved,
  }) async {
    final result = await captureEagerSnapshots(
      server: server,
      routeStream: Stream.fromIterable(routes),
      expectedTotalRoutes: routes.length,
      outputDirectory: outputDirectory,
      viewports: viewports,
      buildDirectory: buildDirectory,
      baselineDirectory: baselineDirectory,
      baselineHashes: baselineHashes,
      baselineMetadata: baselineMetadata,
      onProgress: onProgress,
      onSaved: onSaved,
    );
    return result.capturedCount;
  }

  /// Captures screenshots as [routeStream] emits routes during a build.
  ///
  /// If the page HTML and site CSS match [baselineHashes],
  /// the runner can reuse screenshots from [baselineDirectory].
  /// Calls [onSaved] with the filename of each new or reused screenshot.
  /// Closes [fontCache] when the capture ends.
  Future<({int capturedCount, Map<String, HeaderMetadata> metadata})>
  captureEagerSnapshots({
    required SnapshotServer server,
    required Stream<String> routeStream,
    int? expectedTotalRoutes,
    required Directory outputDirectory,
    List<SnapshotViewport> viewports = SnapshotViewport.all,
    Directory? buildDirectory,
    Directory? baselineDirectory,
    SiteContentHashes? baselineHashes,
    Map<String, HeaderMetadata>? baselineMetadata,
    void Function(String message)? onProgress,
    void Function(String filename)? onSaved,
  }) async {
    final recorder = SnapshotRecorder(
      outputDirectory: outputDirectory,
      viewports: viewports,
      buildDirectory: buildDirectory,
      baselineDirectory: baselineDirectory,
      baselineHashes: baselineHashes,
      baselineMetadata: baselineMetadata,
      expectedTotalRoutes: expectedTotalRoutes,
      log: onProgress ?? print,
      onSaved: onSaved,
    );

    try {
      await switch (backend) {
        .chrome => _captureWithChrome(server, routeStream, recorder),
        .obscura => _captureWithObscura(server, routeStream, recorder),
      };
    } finally {
      fontCache.close();
    }

    recorder.save();
    return (
      capturedCount: recorder.capturedCount,
      metadata: recorder.metadata,
    );
  }

  int get _workerCount => concurrency.clamp(1, 16);

  /// Runs [process] on each of the [tasks], one at a time.
  ///
  /// Multiple workers can share the same queue of tasks.
  static Future<void> _processTasks<T>(
    StreamQueue<T> tasks,
    Future<void> Function(T task) process,
  ) async {
    var next = await tasks.take(1);
    while (next.isNotEmpty) {
      await process(next.single);
      next = await tasks.take(1);
    }
  }

  /// Captures screenshots in parallel with headless Chrome.
  Future<void> _captureWithChrome(
    SnapshotServer server,
    Stream<String> routeStream,
    SnapshotRecorder recorder,
  ) async {
    final chromePath = _findChromeExecutable(customChromePath);
    if (chromePath != null) {
      recorder.log('Chrome executable: $chromePath');
    } else {
      recorder.log(
        'Looking for Chromium or downloading it with Puppeteer...',
      );
    }

    // Use separate browser processes to render and encode PNGs in parallel.
    final browserPoolSize = (_workerCount ~/ 2).clamp(1, 4);
    final browsers = <Browser>[];
    try {
      // Fetch fonts while the browsers start.
      final prewarmFuture = fontCache.prewarm();
      await [
        for (var i = 0; i < browserPoolSize; i++)
          _launchChrome(chromePath).then(browsers.add),
      ].wait;
      await prewarmFuture;

      final tasks = StreamQueue(
        routeStream
            .where((route) => !recorder.tryReuseBaseline(route))
            .expand(
              (route) => [
                for (final viewport in recorder.viewports)
                  (route: route, viewport: viewport),
              ],
            ),
      );

      await [
        for (var i = 0; i < _workerCount; i++)
          _runChromeWorker(
            browsers[i % browsers.length],
            server,
            tasks,
            recorder,
          ),
      ].wait;
    } finally {
      await browsers.map((browser) => browser.close()).wait;
    }
  }

  Future<Browser> _launchChrome(String? executablePath) => puppeteer.launch(
    executablePath: executablePath,
    headless: true,
    args: [
      '--no-sandbox',
      '--disable-setuid-sandbox',
      '--disable-dev-shm-usage',
      '--disable-gpu',
      '--disable-extensions',
      '--disable-background-timer-throttling',
      '--disable-backgrounding-occluded-windows',
      '--disable-renderer-backgrounding',
      '--disable-ipc-flooding-protection',
      // Decode images before painting so screenshots don't omit them.
      '--disable-checker-imaging',
      '--hide-scrollbars',
      '--mute-audio',
      '--no-first-run',
      '--no-default-browser-check',
      '--force-color-profile=srgb',
      '--font-render-hinting=none',
      '--disable-features=Translate,BackForwardCache,MediaRouter',
      if (disableJavaScript) '--disable-javascript',
    ],
  );

  /// Captures [tasks] in a new page of [browser] until none remain.
  Future<void> _runChromeWorker(
    Browser browser,
    SnapshotServer server,
    StreamQueue<({String route, SnapshotViewport viewport})> tasks,
    SnapshotRecorder recorder,
  ) async {
    final page = await browser.newPage();
    try {
      page.defaultNavigationTimeout = const Duration(seconds: 30);
      page.defaultTimeout = const Duration(seconds: 30);
      if (disableJavaScript) {
        await page.setJavaScriptEnabled(false);
      }
      await page.setRequestInterception(true);
      page.onRequest.listen((request) => _handleRequest(request, page, server));

      SnapshotViewport? currentViewport;
      await _processTasks(tasks, (task) async {
        final (:route, :viewport) = task;
        try {
          if (currentViewport != viewport) {
            await page.setViewport(
              DeviceViewport(
                width: viewport.width,
                height: viewport.height,
                deviceScaleFactor: viewport.deviceScaleFactor,
                isMobile: viewport.isMobile,
                hasTouch: viewport.hasTouch,
              ),
            );
            currentViewport = viewport;
          }
          await recorder.saveSnapshot(
            route,
            viewport,
            await _captureChromePage(page, '${server.baseUrl}$route', viewport),
          );
          if (!recorder.readMetadata(route) && !disableJavaScript) {
            await _readMetadataFromPage(page, route, recorder);
          }
        } catch (error) {
          recorder.recordFailure(route, viewport, error);
        }
      });
    } finally {
      await page.close();
    }
  }

  /// Keeps requests on the local server and serves fonts from the cache.
  Future<void> _handleRequest(
    Request request,
    Page page,
    SnapshotServer server,
  ) async {
    try {
      final uri = Uri.tryParse(request.url);
      if (uri
          case Uri(host: 'localhost' || '127.0.0.1') || Uri(scheme: 'data')) {
        await request.continueRequest();
      } else if (uri case Uri(
        host: 'dart.dev' ||
            'www.dart.dev' ||
            'flutter.dev' ||
            'docs.flutter.dev',
      )) {
        // Keep production redirects on the local server.
        final query = uri.hasQuery ? '?${uri.query}' : '';
        await request.continueRequest(
          url: '${server.baseUrl}${uri.path}$query',
        );
      } else if (FontCache.isFontUrl(request.url)) {
        final cached = await fontCache.getOrFetch(
          request.url,
          requestHeaders: request.headers,
        );
        if (cached != null) {
          await request.respond(
            status: cached.status,
            contentType: cached.contentType,
            headers: cached.headers,
            body: cached.bodyBytes,
          );
        } else {
          await request.continueRequest();
        }
      } else if (request.frame != null && request.frame != page.mainFrame) {
        // Send an empty document so Chrome receives the frame's
        // load event even when the external content is blocked.
        await request.respond(
          status: HttpStatus.ok,
          contentType: 'text/html',
          body: '<!DOCTYPE html><html><body></body></html>',
        );
      } else {
        await request.abort();
      }
    } catch (_) {
      try {
        await request.abort();
      } catch (_) {}
    }
  }

  Future<List<int>> _captureChromePage(
    Page page,
    String url,
    SnapshotViewport viewport,
  ) async {
    try {
      await page.goto(url, wait: Until.load);
    } on TimeoutException {
      // Capture what has rendered.
    }

    // This script runs even if the page's own scripts are disabled.
    try {
      await page
          .evaluate<void>(_waitForContentScript, args: [maxHeight])
          .timeout(const Duration(seconds: 10));
    } catch (_) {}

    if (!disableJavaScript) {
      try {
        await page.evaluate<void>('() => new Promise(requestAnimationFrame)');
      } catch (_) {}
    }

    if (maxHeight <= 0) {
      return await page.screenshot(format: .png, fullPage: true);
    }

    final metrics = await page.devTools.page.getLayoutMetrics();
    final pageHeight = metrics.cssContentSize.height.round();
    return await page.screenshot(
      format: .png,
      clip: Rectangle(0, 0, viewport.width, min(pageHeight, maxHeight)),
    );
  }

  /// JavaScript that waits for fonts and images that can be in the screenshot.
  static const String _waitForContentScript = r'''async (maxHeight) => {
    const images = [...document.images].filter((image) =>
      maxHeight <= 0 || image.getBoundingClientRect().top < maxHeight);
    for (const image of images) image.loading = 'eager';
    await Promise.all([
      document.fonts.ready,
      ...images.map((image) => image.decode().catch(() => {})),
    ]);
  }''';

  /// Reads the metadata for [route] from the DOM of [page].
  static Future<void> _readMetadataFromPage(
    Page page,
    String route,
    SnapshotRecorder recorder,
  ) async {
    try {
      final json = await page.evaluate<Map<String, Object?>?>(
        puppeteerHeaderExtractionScript,
      );
      if (json != null) {
        recorder.metadata[route] = HeaderMetadata.fromJson(json);
      }
    } catch (_) {}
  }

  /// Captures screenshots in parallel with Obscura.
  Future<void> _captureWithObscura(
    SnapshotServer server,
    Stream<String> routeStream,
    SnapshotRecorder recorder,
  ) async {
    final obscuraBin = customObscuraPath ?? 'obscura';

    Directory? fontDir;
    try {
      fontDir = await fontCache.ensureTtfFonts();
    } catch (_) {}

    final ObscuraDaemon daemon;
    try {
      daemon = await ObscuraDaemon.start(
        obscuraBin: obscuraBin,
        fontDirectory: fontDir,
        workers: _workerCount,
      );
    } catch (e) {
      stderr.writeln(
        'Error: Could not start Obscura with "$obscuraBin".\n'
        'Check that obscura is on your PATH or specify its path '
        'with --renderer-path.\n'
        'To install Obscura, visit '
        'https://github.com/h4ckf0r0day/obscura/releases.\n'
        '$e',
      );
      return;
    }

    try {
      final fontInfo = fontDir != null ? ' (fonts: ${fontDir.path})' : '';
      recorder.log('Connected to Obscura on port ${daemon.port}$fontInfo');

      final routes = StreamQueue(
        routeStream.where((route) => !recorder.tryReuseBaseline(route)),
      );
      await [
        for (var i = 0; i < _workerCount; i++)
          Future.pause(
            Duration(milliseconds: 50 * i),
          ).then((_) => _runObscuraWorker(daemon, server, routes, recorder)),
      ].wait;
    } finally {
      daemon.close();
    }
  }

  /// Captures [routes] in a session of [daemon] until none remain.
  Future<void> _runObscuraWorker(
    ObscuraDaemon daemon,
    SnapshotServer server,
    StreamQueue<String> routes,
    SnapshotRecorder recorder,
  ) async {
    ObscuraSession? session;
    try {
      await _processTasks(routes, (route) async {
        final remainingViewports = [...recorder.viewports];
        try {
          final activeSession = session ??= await daemon.createWorkerSession(
            disableJavaScript: disableJavaScript,
          );

          // Reuse the loaded page across viewports.
          await activeSession.navigate('${server.baseUrl}$route');
          while (remainingViewports.isNotEmpty) {
            final viewport = remainingViewports.first;
            await recorder.saveSnapshot(
              route,
              viewport,
              await activeSession.captureViewportSnapshot(
                viewport: viewport,
                maxHeight: maxHeight,
              ),
            );
            remainingViewports.removeAt(0);
          }
          recorder.readMetadata(route);
        } catch (error) {
          for (final viewport in remainingViewports) {
            recorder.recordFailure(route, viewport, error);
          }
          // Start the next route in a new session.
          await session?.close();
          session = null;
        }
      });
    } finally {
      await session?.close();
    }
  }

  /// Finds a usable Chrome or Chromium executable on the current platform.
  static String? _findChromeExecutable(String? customPath) {
    if (customPath != null) {
      if (File(customPath).existsSync()) return customPath;
      throw FileSystemException('Could not find Chrome', customPath);
    }

    final candidatePaths = [
      ?Platform.environment['CHROME_EXECUTABLE'],
      ?Platform.environment['PUPPETEER_EXECUTABLE_PATH'],
      if (Platform.isMacOS) ...const [
        '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
        '/Applications/Chromium.app/Contents/MacOS/Chromium',
        '/Applications/Google Chrome Canary.app/Contents/MacOS/Google Chrome Canary',
        '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
      ],
      if (Platform.isLinux) ...const [
        '/usr/bin/google-chrome',
        '/usr/bin/google-chrome-stable',
        '/usr/bin/chromium',
        '/usr/bin/chromium-browser',
        '/snap/bin/chromium',
      ],
      if (Platform.isWindows) ...const [
        r'C:\Program Files\Google\Chrome\Application\chrome.exe',
        r'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe',
        r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
      ],
    ];

    return candidatePaths
        .where((candidate) => File(candidate).existsSync())
        .firstOrNull;
  }
}
