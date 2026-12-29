// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;
import 'package:visual_diff/visual_diff.dart';

import '../sites.dart';
import '../utils.dart';
import 'build.dart';

/// A command to compare screenshots and page metadata with a saved baseline.
final class VisualDiffCommand extends Command<int> {
  static const String _updateBaselineFlag = 'update-baseline';
  static const String _updateFlag = 'update';
  static const String _fromOption = 'from';
  static const String _branchOption = 'branch';
  static const String _currentFlag = 'current';
  static const String _buildFlag = 'build';
  static const String _openFlag = 'open';
  static const String _serveFlag = 'serve';
  static const String _routeOption = 'route';
  static const String _routeFilterOption = 'route-filter';
  static const String _limitOption = 'limit';
  static const String _viewportOption = 'viewport';
  static const String _concurrencyOption = 'concurrency';
  static const String _chromePathOption = 'chrome-path';
  static const String _outputDirOption = 'output-dir';
  static const String _maxHeightOption = 'max-height';
  static const String _javascriptFlag = 'javascript';
  static const String _minDiffPixelsOption = 'min-diff-pixels';
  static const String _rendererOption = 'renderer';
  static const String _rendererPathOption = 'renderer-path';
  static const String _obscuraPathOption = 'obscura-path';
  static const String _configOption = 'config';
  static const String _allRoutesFlag = 'all-routes';
  static const String _retryFailedFlag = 'retry-failed';

  VisualDiffCommand() {
    argParser.addFlag(
      _updateBaselineFlag,
      defaultsTo: false,
      negatable: false,
      help:
          'Copy saved screenshots to the baseline. '
          'Use --route to update only specific pages.',
    );
    argParser.addFlag(
      _updateFlag,
      defaultsTo: false,
      negatable: false,
      help: 'Alias for --update-baseline.',
    );
    argParser.addOption(
      _fromOption,
      help: 'Create a baseline from a Git ref, for example --from=main.',
    );
    argParser.addOption(
      _branchOption,
      help:
          'Compare a Git ref with the saved baseline. '
          'Defaults to your working tree.',
    );
    argParser.addFlag(
      _currentFlag,
      defaultsTo: false,
      negatable: false,
      help: 'Create a baseline from your working tree.',
    );
    argParser.addFlag(
      _buildFlag,
      defaultsTo: true,
      help: 'Build the site before capturing screenshots.',
    );
    argParser.addFlag(
      _openFlag,
      defaultsTo: true,
      help: 'Start the review server and open the report in your browser.',
    );
    argParser.addFlag(
      _serveFlag,
      defaultsTo: false,
      negatable: false,
      help: 'Serve the saved report without capturing new screenshots.',
    );
    argParser.addMultiOption(
      _routeOption,
      splitCommas: true,
      help: 'Select routes by path, such as --route=/cookbook.',
    );
    argParser.addOption(
      _routeFilterOption,
      help: 'Only include paths that match this regular expression.',
    );
    argParser.addOption(
      _limitOption,
      help: 'Limit the number of routes to capture.',
    );
    argParser.addOption(
      _viewportOption,
      defaultsTo: 'all',
      allowed: ['all', 'desktop', 'mobile'],
      help: 'Choose which viewport sizes to capture.',
    );
    argParser.addOption(
      _concurrencyOption,
      defaultsTo: '4',
      help: 'Set the number of parallel capture workers.',
    );
    argParser.addOption(
      _chromePathOption,
      help: 'Path to the Chrome or Chromium executable.',
    );
    argParser.addOption(
      _outputDirOption,
      help: 'Directory for the baseline, screenshots, and report.',
    );
    argParser.addOption(
      _maxHeightOption,
      defaultsTo: '4500',
      help:
          'Limit screenshot height in pixels. '
          'Use 0 to remove the limit.',
    );
    argParser.addFlag(
      _javascriptFlag,
      defaultsTo: false,
      negatable: true,
      help: 'Run JavaScript while capturing screenshots.',
    );
    argParser.addOption(
      _minDiffPixelsOption,
      defaultsTo: '50',
      help:
          'Minimum number of pixels that must differ '
          'to flag a visual change.',
    );
    argParser.addOption(
      _rendererOption,
      defaultsTo: 'chrome',
      allowed: ['chrome', 'obscura'],
      help: 'Choose the browser to capture screenshots.',
    );
    argParser.addOption(
      _rendererPathOption,
      help: 'Path to the executable for the selected renderer.',
    );
    argParser.addOption(
      _obscuraPathOption,
      help: 'Path to the Obscura executable.',
    );
    argParser.addOption(
      _configOption,
      help: 'Path to a YAML file with route selection rules.',
    );
    argParser.addFlag(
      _allRoutesFlag,
      defaultsTo: false,
      negatable: false,
      help: 'Ignore route sampling limits but keep exclusions.',
    );
    argParser.addFlag(
      _retryFailedFlag,
      defaultsTo: false,
      negatable: false,
      help: 'Retry only routes that failed in the previous comparison.',
    );
  }

  @override
  String get description =>
      'Compare screenshots and page metadata with a saved baseline.';

  @override
  String get name => 'visual-diff';

  @override
  Future<int> run() async {
    final site = selectedSite;
    final results = argResults;

    final updateBaselineRequested =
        results.get<bool>(_updateBaselineFlag, false) ||
        results.get<bool>(_updateFlag, false);
    final fromBranch = results?.option(_fromOption);
    final useCurrentForBaseline = results.get<bool>(_currentFlag, false);

    if (fromBranch != null && useCurrentForBaseline) {
      usageException('Specify either --$_fromOption or --$_currentFlag.');
    }

    final isBaselineOperation =
        updateBaselineRequested || fromBranch != null || useCurrentForBaseline;

    final shouldBuild = results.get<bool>(_buildFlag, true);
    final shouldOpen = results.get<bool>(_openFlag, true);
    final serveOnly = results.get<bool>(_serveFlag, false);
    final explicitRoutes = results?.multiOption(_routeOption);
    final filterPattern = results?.option(_routeFilterOption);
    final limitStr = results?.option(_limitOption);
    final limit = limitStr != null ? int.tryParse(limitStr) : null;
    final viewportChoice = results?.option(_viewportOption) ?? 'all';
    final concurrency =
        int.tryParse(results?.option(_concurrencyOption) ?? '4') ?? 4;
    final rendererName = results?.option(_rendererOption) ?? 'chrome';
    final backend = rendererName == 'obscura'
        ? SnapshotBackend.obscura
        : SnapshotBackend.chrome;
    final customRendererPath = results?.option(_rendererPathOption);
    final obscuraPath =
        results?.option(_obscuraPathOption) ?? customRendererPath;
    final chromePath =
        results?.option(_chromePathOption) ??
        (backend == SnapshotBackend.chrome ? customRendererPath : null);
    final configPath = results?.option(_configOption);
    final allRoutes = results.get<bool>(_allRoutesFlag, false);
    final retryFailed = results.get<bool>(_retryFailedFlag, false);
    final maxHeight =
        int.tryParse(results?.option(_maxHeightOption) ?? '4500') ?? 4500;
    final enableJavaScript = results.get<bool>(_javascriptFlag, false);
    final minDiffPixels =
        int.tryParse(results?.option(_minDiffPixelsOption) ?? '50') ?? 50;

    final VisualDiffConfig? config;
    if (configPath != null) {
      final configFile = File(configPath);
      if (!configFile.existsSync()) {
        usageException('Configuration file not found: $configPath');
      }
      config = VisualDiffConfig.loadFromFile(configFile);
    } else {
      final siteConfigFile = File(
        path.join(repositoryRoot, site.directory, 'visual_diff.yaml'),
      );
      if (siteConfigFile.existsSync()) {
        config = VisualDiffConfig.loadFromFile(siteConfigFile);
      } else {
        config = VisualDiffConfig.findConfig(Directory(repositoryRoot));
      }
    }

    final RegExp? filterRegex;
    if (filterPattern != null && filterPattern.isNotEmpty) {
      try {
        filterRegex = RegExp(filterPattern);
      } on FormatException catch (e) {
        usageException(
          'Invalid regular expression for --$_routeFilterOption: ${e.message}',
        );
      }
    } else {
      filterRegex = null;
    }

    final List<SnapshotViewport> viewports;
    switch (viewportChoice) {
      case 'desktop':
        viewports = [SnapshotViewport.desktop];
      case 'mobile':
        viewports = [SnapshotViewport.mobile];
      case 'all':
      default:
        viewports = SnapshotViewport.all;
    }

    final customOutputDir = results?.option(_outputDirOption);
    final visualDiffDir = Directory(
      customOutputDir ?? path.join(repositoryRoot, '.visual-diff', site.name),
    );
    final baselineDir = Directory(path.join(visualDiffDir.path, 'baseline'));
    final currentDir = Directory(path.join(visualDiffDir.path, 'current'));
    final diffOutputDir = Directory(path.join(visualDiffDir.path, 'diff'));

    var effectiveExplicitRoutes = explicitRoutes;
    if (retryFailed) {
      final manifestFile = File(
        path.join(visualDiffDir.path, 'diff_manifest.json'),
      );
      final failedFile = File(path.join(currentDir.path, 'failed.json'));
      final failedRoutes = <String>{};

      if (manifestFile.existsSync()) {
        try {
          final prevManifest = DiffManifest.loadFromFile(manifestFile);
          for (final entry in prevManifest.entries) {
            if (entry.status == DiffStatus.failed) {
              failedRoutes.add(entry.route);
            }
          }
        } catch (_) {}
      }
      if (failedFile.existsSync()) {
        try {
          final json =
              jsonDecode(failedFile.readAsStringSync()) as Map<String, dynamic>;
          for (final filename in json.keys) {
            failedRoutes.add(parseSnapshotName(filename).route);
          }
        } catch (_) {}
      }

      if (failedRoutes.isEmpty) {
        print('No failed routes to retry.');
        return 0;
      }

      effectiveExplicitRoutes = failedRoutes.toList()..sort();
      final count = effectiveExplicitRoutes.length;
      print('Retrying $count failed ${count == 1 ? 'route' : 'routes'}...');
    }

    final isTargeted =
        (effectiveExplicitRoutes != null &&
            effectiveExplicitRoutes.isNotEmpty) ||
        filterPattern != null ||
        limit != null;

    if (!visualDiffDir.existsSync()) {
      visualDiffDir.createSync(recursive: true);
    }

    if (serveOnly) {
      return await _startReviewServer(
        visualDiffDir: visualDiffDir,
        shouldOpen: shouldOpen,
      );
    }

    final runner = SnapshotRunner(
      backend: backend,
      customChromePath: chromePath,
      customObscuraPath: obscuraPath,
      concurrency: concurrency,
      hideCookieBanner: true,
      maxHeight: maxHeight,
      disableJavaScript: !enableJavaScript,
      fontCacheDirectory: Directory(
        path.join(repositoryRoot, '.visual-diff', '.font-cache'),
      ),
    );

    final totalStopwatch = Stopwatch()..start();

    // Each baseline operation ends without running a comparison.
    if (isBaselineOperation) {
      if (fromBranch != null) {
        return await _createBaselineFromBranch(
          site: site,
          fromBranch: fromBranch,
          baselineDir: baselineDir,
          isTargeted: isTargeted,
          explicitRoutes: effectiveExplicitRoutes,
          filterRegex: filterRegex,
          limit: limit,
          config: config,
          disableLimits: allRoutes,
          viewports: viewports,
          runner: runner,
          shouldBuild: shouldBuild,
        );
      } else if (useCurrentForBaseline) {
        return await _createBaselineFromCurrent(
          site: site,
          baselineDir: baselineDir,
          isTargeted: isTargeted,
          explicitRoutes: effectiveExplicitRoutes,
          filterRegex: filterRegex,
          limit: limit,
          config: config,
          disableLimits: allRoutes,
          viewports: viewports,
          runner: runner,
          shouldBuild: shouldBuild,
        );
      } else {
        return await _updateBaselineFromExistingSnapshots(
          site: site,
          baselineDir: baselineDir,
          currentDir: currentDir,
          diffOutputDir: diffOutputDir,
          visualDiffDir: visualDiffDir,
          isTargeted: isTargeted,
          explicitRoutes: effectiveExplicitRoutes,
          viewports: viewports,
          minDiffPixels: minDiffPixels,
        );
      }
    }

    final baselineSnapshotCount = _countPngSnapshots(baselineDir);
    if (baselineSnapshotCount == 0) {
      final command = 'dart run dash_site --site=${site.name} visual-diff';
      final outputOption = customOutputDir == null
          ? ''
          : ' --output-dir="$customOutputDir"';
      stderr.writeln(
        'Error: No baseline screenshots in ${baselineDir.path}.\n'
        'Run one of these commands to create a baseline.\n\n'
        'From the main branch:\n'
        '  $command --from=main$outputOption\n'
        'From your working tree:\n'
        '  $command --current$outputOption',
      );
      return 1;
    }

    print('Baseline screenshots: $baselineSnapshotCount');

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

    final baselineHashes = SiteContentHashes.loadFromFile(
      File(path.join(baselineDir.path, 'content_hashes.json')),
    );

    final branchRef = results?.option(_branchOption);
    GitWorktree? branchWorktree;
    final Directory currentBuildDir;

    if (branchRef != null) {
      print('Comparing "$branchRef" with the saved baseline...');
      branchWorktree = await GitWorktree.create(
        repositoryRoot: repositoryRoot,
        baseRef: branchRef,
      );
      currentBuildDir = Directory(
        path.join(branchWorktree.directory.path, site.buildOutputDirectory),
      );
    } else {
      currentBuildDir = Directory(
        path.join(repositoryRoot, site.buildOutputDirectory),
      );
    }
    if (!currentBuildDir.existsSync()) {
      currentBuildDir.createSync(recursive: true);
    }

    // Keep results for other routes when comparing a subset.
    if (!isTargeted && currentDir.existsSync()) {
      currentDir.deleteSync(recursive: true);
    }
    currentDir.createSync(recursive: true);

    if (!isTargeted && diffOutputDir.existsSync()) {
      diffOutputDir.deleteSync(recursive: true);
    }
    diffOutputDir.createSync(recursive: true);

    try {
      final indexFile = File(path.join(currentBuildDir.path, 'index.html'));
      final Future<int> buildFuture;
      final buildStopwatch = Stopwatch();
      Duration? indexReadyElapsed;
      Duration? buildElapsed;

      if (shouldBuild) {
        if (branchWorktree != null) {
          print('Resolving dependencies for "$branchRef"...');
          final pubGetResult = await Process.run('dart', [
            'pub',
            'get',
          ], workingDirectory: branchWorktree.directory.path);
          if (pubGetResult.exitCode != 0) {
            stderr.writeln(
              'Error: Could not resolve dependencies for "$branchRef".\n'
              '${pubGetResult.stderr}',
            );
            await branchWorktree.cleanup(repositoryRoot: repositoryRoot);
            return pubGetResult.exitCode;
          }

          print('Building ${site.name} from "$branchRef"...');
          buildStopwatch.start();
          final buildResult = await Process.run('dart', [
            'run',
            'dash_site',
            '--site=${site.name}',
            'build',
          ], workingDirectory: branchWorktree.directory.path);
          buildElapsed = buildStopwatch.elapsed;
          if (buildResult.exitCode != 0) {
            stderr.writeln(
              'Error: Could not build ${site.name} from "$branchRef".\n'
              '${buildResult.stderr}',
            );
            await branchWorktree.cleanup(repositoryRoot: repositoryRoot);
            return buildResult.exitCode;
          }
          buildFuture = Future.value(0);
        } else {
          print('Building ${site.name} from your working tree...');
          if (isTargeted) {
            print('To reuse an existing build, pass --no-build.');
          }

          // Wait for the new index before capturing pages from this build.
          if (indexFile.existsSync()) {
            try {
              indexFile.deleteSync();
            } catch (_) {}
          }

          buildStopwatch.start();
          buildFuture = buildSite(site, productionRelease: false).then((code) {
            buildElapsed = buildStopwatch.elapsed;
            return code;
          });
        }
      } else {
        buildFuture = Future.value(0);
      }

      var buildDone = false;
      unawaited(buildFuture.whenComplete(() => buildDone = true));

      // Start capturing pages as soon as the build produces index.html.
      while (!buildDone && !indexFile.existsSync()) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (shouldBuild) {
        indexReadyElapsed = buildStopwatch.elapsed;
      }

      if (buildDone) {
        final exitCode = await buildFuture;
        if (exitCode != 0) {
          stderr.writeln('Error: Site build failed with exit code $exitCode.');
          return exitCode;
        }
      }

      print('Starting the local server to capture screenshots...');
      final server = await SnapshotServer.start(currentBuildDir);
      final capturedRoutes = <String>{};
      final snapshotStopwatch = Stopwatch()..start();

      try {
        final routeStream = watchBuildRoutes(
          currentBuildDir,
          buildFuture: buildFuture,
          explicitRoutes: effectiveExplicitRoutes,
          filter: filterRegex,
          limit: limit,
          config: config,
          baselineHashes: baselineHashes,
          disableLimits: allRoutes,
        );

        await runner.captureEagerSnapshots(
          server: server,
          routeStream: routeStream.map((r) {
            capturedRoutes.add(r);
            return r;
          }),
          outputDirectory: currentDir,
          viewports: viewports,
          buildDirectory: currentBuildDir,
          baselineDirectory: baselineDir,
          baselineHashes: baselineHashes,
          baselineMetadata: baselineMetaMap,
          onProgress: print,
        );
      } finally {
        await server.close();
      }
      final snapshotElapsed = snapshotStopwatch.elapsed;

      final buildExitCode = await buildFuture;
      if (buildExitCode != 0) {
        stderr.writeln(
          'Error: Site build failed with exit code $buildExitCode.',
        );
        return buildExitCode;
      }

      if (capturedRoutes.isEmpty) {
        stderr.writeln(
          'Error: No matching routes in ${currentBuildDir.path}.\n'
          'Check the route filters and make sure the site is built.',
        );
        return 1;
      }

      if (isTargeted) {
        print('Selected routes: ${capturedRoutes.length}');
        for (final r in capturedRoutes.take(5)) {
          print('  $r');
        }
        if (capturedRoutes.length > 5) {
          print('  ... and ${capturedRoutes.length - 5} more');
        }
        print('');
      }

      print('Saved current screenshots to ${currentDir.path}.');

      final manifestFile = File(
        path.join(visualDiffDir.path, 'diff_manifest.json'),
      );
      final differ = BatchDiffer(
        pixelDiffer: PixelDiffer(minDiffPixels: minDiffPixels),
      );
      final diffStopwatch = Stopwatch()..start();
      final manifest = await differ.run(
        baselineDir: baselineDir,
        currentDir: currentDir,
        diffOutputDir: diffOutputDir,
        manifestFile: manifestFile,
        site: site.name,
        baseRef: 'baseline',
        targetRoutes: isTargeted ? capturedRoutes : null,
        targetViewports: viewports.length < SnapshotViewport.all.length
            ? viewports.map((v) => v.name).toSet()
            : null,
        onProgress: print,
      );
      final diffElapsed = diffStopwatch.elapsed;

      totalStopwatch.stop();

      print('\nReport data: ${manifestFile.path}');
      print('\nTiming');
      print('  Total time:       ${_formatDuration(totalStopwatch.elapsed)}');
      final totalBuildElapsed = buildElapsed;
      if (shouldBuild && totalBuildElapsed != null) {
        final indexInfo = indexReadyElapsed != null
            ? ' (index.html ready in ${_formatDuration(indexReadyElapsed)})'
            : '';
        print(
          '  Site build:       '
          '${_formatDuration(totalBuildElapsed)}$indexInfo',
        );
      }
      print('  Screenshots:      ${_formatDuration(snapshotElapsed)}');
      print('  Comparison:       ${_formatDuration(diffElapsed)}');

      if (shouldOpen) {
        return await _startReviewServer(
          visualDiffDir: visualDiffDir,
          shouldOpen: true,
        );
      }

      return manifest.hasDiff ? 1 : 0;
    } finally {
      if (branchWorktree != null) {
        await branchWorktree.cleanup(repositoryRoot: repositoryRoot);
      }
    }
  }

  Future<int> _startReviewServer({
    required Directory visualDiffDir,
    required bool shouldOpen,
  }) async {
    final webDir = Directory(
      path.join(repositoryRoot, 'packages', 'visual_diff', 'web'),
    );
    final clientJs = File(path.join(webDir.path, 'main.client.dart.js'));
    if (_needsClientJsCompilation(clientJs, webDir)) {
      print('Compiling the report viewer...');
      final compileStopwatch = Stopwatch()..start();
      final res = await Process.run('dart', [
        'compile',
        'js',
        path.join(webDir.path, 'main.dart'),
        '-o',
        clientJs.path,
        '-O2',
      ]);
      compileStopwatch.stop();
      if (res.exitCode != 0) {
        stderr.writeln(
          'Warning: Could not compile the report viewer.\n${res.stderr}',
        );
      } else {
        print(
          'Compiled the report viewer in '
          '${_formatDuration(compileStopwatch.elapsed)}.',
        );
        final legacyJs = File(path.join(webDir.path, 'main.dart.js'));
        clientJs.copySync(legacyJs.path);
      }
    }

    final reviewServer = await VisualDiffServer.start(
      visualDiffDirectory: visualDiffDir,
      webAppDirectory: webDir,
    );

    print('\nReview the report at ${reviewServer.url}');
    if (shouldOpen) {
      await VisualDiffServer.openInBrowser(reviewServer.url);
    }

    if (stdout.hasTerminal) {
      print('Press Ctrl+C to stop the review server.');
      final sigint = ProcessSignal.sigint.watch();
      final sigterm = Platform.isWindows ? null : ProcessSignal.sigterm.watch();
      await Future.any([sigint.first, if (sigterm != null) sigterm.first]);
      await reviewServer.close();
      print('\nReview server stopped.');
    }

    return 0;
  }

  Future<int> _createBaselineFromBranch({
    required Site site,
    required String fromBranch,
    required Directory baselineDir,
    required bool isTargeted,
    required List<String>? explicitRoutes,
    required RegExp? filterRegex,
    required int? limit,
    VisualDiffConfig? config,
    bool disableLimits = false,
    required List<SnapshotViewport> viewports,
    required SnapshotRunner runner,
    required bool shouldBuild,
  }) async {
    final totalStopwatch = Stopwatch()..start();
    Duration? pubGetElapsed;
    Duration? buildElapsed;

    print('Creating a baseline from "$fromBranch"...');

    final worktree = await GitWorktree.create(
      repositoryRoot: repositoryRoot,
      baseRef: fromBranch,
    );

    try {
      if (shouldBuild) {
        print('Resolving dependencies for "$fromBranch"...');
        final pubGetStopwatch = Stopwatch()..start();
        final pubGetResult = await Process.run('dart', [
          'pub',
          'get',
        ], workingDirectory: worktree.directory.path);
        pubGetElapsed = pubGetStopwatch.elapsed;
        if (pubGetResult.exitCode != 0) {
          stderr.writeln(
            'Error: Could not resolve dependencies for "$fromBranch".\n'
            '${pubGetResult.stderr}',
          );
          return pubGetResult.exitCode;
        }

        print('Building ${site.name} from "$fromBranch"...');
        final buildStopwatch = Stopwatch()..start();
        final buildResult = await Process.run('dart', [
          'run',
          'dash_site',
          '--site=${site.name}',
          'build',
        ], workingDirectory: worktree.directory.path);
        buildElapsed = buildStopwatch.elapsed;
        if (buildResult.exitCode != 0) {
          stderr.writeln(
            'Error: Could not build ${site.name} from "$fromBranch".\n'
            '${buildResult.stderr}',
          );
          return buildResult.exitCode;
        }
      }

      final baselineBuildDir = Directory(
        path.join(worktree.directory.path, site.buildOutputDirectory),
      );
      if (!baselineBuildDir.existsSync()) {
        stderr.writeln(
          'Error: No baseline build in ${baselineBuildDir.path}.\n'
          'Try again without --no-build.',
        );
        return 1;
      }

      final baselineRoutes = discoverRoutes(
        baselineBuildDir,
        explicitRoutes: explicitRoutes,
        filter: filterRegex,
        limit: limit,
        config: config,
        disableLimits: disableLimits,
      );

      if (baselineRoutes.isEmpty) {
        stderr.writeln(
          'Error: No matching routes in ${baselineBuildDir.path}.\n'
          'Check the route filters and sampling rules.',
        );
        return 1;
      }

      if (!isTargeted && baselineDir.existsSync()) {
        baselineDir.deleteSync(recursive: true);
      }
      baselineDir.createSync(recursive: true);

      print('Starting the local server to capture baseline screenshots...');
      final server = await SnapshotServer.start(baselineBuildDir);
      final snapshotStopwatch = Stopwatch()..start();
      try {
        await runner.captureSnapshots(
          server: server,
          routes: baselineRoutes,
          outputDirectory: baselineDir,
          viewports: viewports,
          buildDirectory: baselineBuildDir,
          onProgress: print,
        );
      } finally {
        await server.close();
      }
      final snapshotElapsed = snapshotStopwatch.elapsed;

      totalStopwatch.stop();

      print(
        'Saved baseline screenshots from "$fromBranch" to '
        '${baselineDir.path}.\n',
      );
      print('Baseline timing');
      print('  Total time:       ${_formatDuration(totalStopwatch.elapsed)}');
      if (shouldBuild) {
        if (pubGetElapsed != null) {
          print('  Dependencies:     ${_formatDuration(pubGetElapsed)}');
        }
        if (buildElapsed != null) {
          print('  Site build:       ${_formatDuration(buildElapsed)}');
        }
      }
      print('  Screenshots:      ${_formatDuration(snapshotElapsed)}');
      print('');
      return 0;
    } finally {
      await worktree.cleanup(repositoryRoot: repositoryRoot);
    }
  }

  Future<int> _createBaselineFromCurrent({
    required Site site,
    required Directory baselineDir,
    required bool isTargeted,
    required List<String>? explicitRoutes,
    required RegExp? filterRegex,
    required int? limit,
    VisualDiffConfig? config,
    bool disableLimits = false,
    required List<SnapshotViewport> viewports,
    required SnapshotRunner runner,
    required bool shouldBuild,
  }) async {
    final totalStopwatch = Stopwatch()..start();
    final buildStopwatch = Stopwatch();
    Duration? indexReadyElapsed;
    Duration? buildElapsed;

    print('Creating a baseline from your working tree...');

    final currentBuildDir = Directory(
      path.join(repositoryRoot, site.buildOutputDirectory),
    );
    if (!currentBuildDir.existsSync()) {
      currentBuildDir.createSync(recursive: true);
    }

    final indexFile = File(path.join(currentBuildDir.path, 'index.html'));
    final Future<int> buildFuture;
    if (shouldBuild) {
      print('Building ${site.name} from your working tree...');
      if (indexFile.existsSync()) {
        try {
          indexFile.deleteSync();
        } catch (_) {}
      }
      buildStopwatch.start();
      buildFuture = buildSite(site, productionRelease: false).then((code) {
        buildElapsed = buildStopwatch.elapsed;
        return code;
      });
    } else {
      buildFuture = Future.value(0);
    }

    var buildDone = false;
    unawaited(buildFuture.whenComplete(() => buildDone = true));

    // Start capturing pages as soon as the build produces index.html.
    while (!buildDone && !indexFile.existsSync()) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (shouldBuild) {
      indexReadyElapsed = buildStopwatch.elapsed;
    }

    if (buildDone) {
      final exitCode = await buildFuture;
      if (exitCode != 0) {
        stderr.writeln('Error: Site build failed with exit code $exitCode.');
        return exitCode;
      }
    }

    if (!isTargeted && baselineDir.existsSync()) {
      baselineDir.deleteSync(recursive: true);
    }
    baselineDir.createSync(recursive: true);

    print('Starting the local server to capture baseline screenshots...');
    final server = await SnapshotServer.start(currentBuildDir);
    final snapshotStopwatch = Stopwatch()..start();
    try {
      final routeStream = watchBuildRoutes(
        currentBuildDir,
        buildFuture: buildFuture,
        explicitRoutes: explicitRoutes,
        filter: filterRegex,
        limit: limit,
        config: config,
        disableLimits: disableLimits,
      );

      await runner.captureEagerSnapshots(
        server: server,
        routeStream: routeStream,
        outputDirectory: baselineDir,
        viewports: viewports,
        buildDirectory: currentBuildDir,
        onProgress: print,
      );
    } finally {
      await server.close();
    }
    final snapshotElapsed = snapshotStopwatch.elapsed;

    final buildExitCode = await buildFuture;
    if (buildExitCode != 0) {
      stderr.writeln('Error: Site build failed with exit code $buildExitCode.');
      return buildExitCode;
    }

    totalStopwatch.stop();
    print('Saved baseline screenshots to ${baselineDir.path}.\n');
    print('Baseline timing');
    print('  Total time:       ${_formatDuration(totalStopwatch.elapsed)}');
    final totalBuildElapsed = buildElapsed;
    if (shouldBuild && totalBuildElapsed != null) {
      final indexInfo = indexReadyElapsed != null
          ? ' (index.html ready in ${_formatDuration(indexReadyElapsed)})'
          : '';
      print(
        '  Site build:       '
        '${_formatDuration(totalBuildElapsed)}$indexInfo',
      );
    }
    print('  Screenshots:      ${_formatDuration(snapshotElapsed)}');
    print('');
    return 0;
  }

  Future<int> _updateBaselineFromExistingSnapshots({
    required Site site,
    required Directory baselineDir,
    required Directory currentDir,
    required Directory diffOutputDir,
    required Directory visualDiffDir,
    required bool isTargeted,
    required List<String>? explicitRoutes,
    required List<SnapshotViewport> viewports,
    int minDiffPixels = 50,
  }) async {
    final currentSnapshotCount = _countPngSnapshots(currentDir);
    if (currentSnapshotCount == 0) {
      stderr.writeln(
        'Error: No current screenshots in ${currentDir.path}.\n'
        'Run visual-diff without --update-baseline to capture screenshots.\n'
        'To create a baseline, use --from=main or --current.',
      );
      return 1;
    }

    if (!baselineDir.existsSync()) {
      baselineDir.createSync(recursive: true);
    }

    if (isTargeted && explicitRoutes != null && explicitRoutes.isNotEmpty) {
      print('Updating the baseline for the selected routes...');
      for (final route in explicitRoutes) {
        for (final vp in viewports) {
          final filename = snapshotFileName(route, vp.name);
          final currentFile = File(path.join(currentDir.path, filename));
          if (currentFile.existsSync()) {
            currentFile.copySync(path.join(baselineDir.path, filename));
          }
          final diffFile = File(path.join(diffOutputDir.path, filename));
          if (diffFile.existsSync()) {
            diffFile.deleteSync();
          }
        }
      }
      print('Updated the baseline for the selected routes.');
    } else {
      print('Copying all current screenshots to the baseline...');
      for (final entity in currentDir.listSync()) {
        if (entity is File && entity.path.endsWith('.png')) {
          entity.copySync(
            path.join(baselineDir.path, path.basename(entity.path)),
          );
        }
      }
      final currentMeta = File(path.join(currentDir.path, 'metadata.json'));
      if (currentMeta.existsSync()) {
        currentMeta.copySync(path.join(baselineDir.path, 'metadata.json'));
      }
      final currentHashes = File(
        path.join(currentDir.path, 'content_hashes.json'),
      );
      if (currentHashes.existsSync()) {
        currentHashes.copySync(
          path.join(baselineDir.path, 'content_hashes.json'),
        );
      }
      if (diffOutputDir.existsSync()) {
        for (final entity in diffOutputDir.listSync()) {
          if (entity is File && entity.path.endsWith('.png')) {
            entity.deleteSync();
          }
        }
      }
      print('Updated the baseline.');
    }

    final manifestFile = File(
      path.join(visualDiffDir.path, 'diff_manifest.json'),
    );
    if (manifestFile.existsSync()) {
      final differ = BatchDiffer(
        pixelDiffer: PixelDiffer(minDiffPixels: minDiffPixels),
      );
      await differ.run(
        baselineDir: baselineDir,
        currentDir: currentDir,
        diffOutputDir: diffOutputDir,
        manifestFile: manifestFile,
        site: site.name,
        baseRef: 'baseline',
        targetRoutes: isTargeted ? explicitRoutes?.toSet() : null,
      );
    }

    return 0;
  }

  bool _needsClientJsCompilation(File clientJs, Directory webDir) {
    if (!clientJs.existsSync()) return true;
    final jsModTime = clientJs.lastModifiedSync();
    final libDir = Directory(
      path.join(repositoryRoot, 'packages', 'visual_diff', 'lib'),
    );
    for (final dir in [libDir, webDir]) {
      if (!dir.existsSync()) continue;
      for (final entity in dir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          if (entity.lastModifiedSync().isAfter(jsModTime)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  static int _countPngSnapshots(Directory directory) {
    if (!directory.existsSync()) return 0;
    var count = 0;
    for (final entity in directory.listSync()) {
      if (entity is File && entity.path.endsWith('.png')) {
        count++;
      }
    }
    return count;
  }

  static String _formatDuration(Duration d) {
    if (d.inMinutes >= 1) {
      final secs = (d.inMilliseconds % 60000) / 1000;
      return '${d.inMinutes} min ${secs.toStringAsFixed(1)} s';
    }
    return '${(d.inMilliseconds / 1000).toStringAsFixed(1)} s';
  }
}
