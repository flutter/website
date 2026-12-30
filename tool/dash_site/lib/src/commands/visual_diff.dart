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
  static const String _outputDirOption = 'output-dir';
  static const String _maxHeightOption = 'max-height';
  static const String _javascriptFlag = 'javascript';
  static const String _minDiffPixelsOption = 'min-diff-pixels';
  static const String _rendererOption = 'renderer';
  static const String _rendererPathOption = 'renderer-path';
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
      help:
          'Build the site before capturing screenshots. '
          'Required with --from and --branch.',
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
    final argResults = this.argResults!;

    final updateBaselineRequested = argResults.flag(_updateBaselineFlag);
    final fromBranch = argResults.option(_fromOption);
    final useCurrentForBaseline = argResults.flag(_currentFlag);

    if (fromBranch != null && useCurrentForBaseline) {
      usageException('Specify either --$_fromOption or --$_currentFlag.');
    }

    final isBaselineOperation =
        updateBaselineRequested || fromBranch != null || useCurrentForBaseline;

    final shouldBuild = argResults.flag(_buildFlag);
    final branchRef = argResults.option(_branchOption);
    if (!shouldBuild && (fromBranch != null || branchRef != null)) {
      final refOption = fromBranch != null ? _fromOption : _branchOption;
      final alternative = fromBranch != null
          ? 'To create a baseline from an existing local build, '
                'use --$_currentFlag --no-$_buildFlag.'
          : 'To compare an existing local build, '
                'use --no-$_buildFlag without --$_branchOption.';
      usageException(
        "Can't use --no-$_buildFlag with --$refOption, "
        'which builds the site in a temporary Git worktree.\n'
        '$alternative',
      );
    }

    final shouldOpen = argResults.flag(_openFlag);
    final serveOnly = argResults.flag(_serveFlag);
    final explicitRoutes = argResults.multiOption(_routeOption);
    final filterPattern = argResults.option(_routeFilterOption);
    final limitStr = argResults.option(_limitOption);
    final limit = limitStr != null ? int.tryParse(limitStr) : null;
    final viewports = switch (argResults.option(_viewportOption)) {
      'desktop' => const <SnapshotViewport>[.desktop],
      'mobile' => const <SnapshotViewport>[.mobile],
      _ => SnapshotViewport.all,
    };
    final concurrency =
        int.tryParse(argResults.option(_concurrencyOption)!) ?? 4;
    final backend = SnapshotBackend.values.byName(
      argResults.option(_rendererOption)!,
    );
    final rendererPath = argResults.option(_rendererPathOption);
    if (backend == .chrome &&
        rendererPath != null &&
        !File(rendererPath).existsSync()) {
      usageException('Chrome executable not found: $rendererPath');
    }
    final configPath = argResults.option(_configOption);
    final allRoutes = argResults.flag(_allRoutesFlag);
    final retryFailed = argResults.flag(_retryFailedFlag);
    final maxHeight =
        int.tryParse(argResults.option(_maxHeightOption)!) ?? 4500;
    final enableJavaScript = argResults.flag(_javascriptFlag);
    final minDiffPixels =
        int.tryParse(argResults.option(_minDiffPixelsOption)!) ?? 50;

    final configFile = File(
      configPath ??
          path.join(repositoryRoot, site.directory, 'visual_diff.yaml'),
    );
    if (configPath != null && !configFile.existsSync()) {
      usageException('Configuration file not found: $configPath');
    }
    final VisualDiffConfig? config;
    try {
      config = VisualDiffConfig.loadFromFile(configFile);
    } on FormatException catch (e) {
      usageException('Invalid configuration in ${configFile.path}:\n$e');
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

    final customOutputDir = argResults.option(_outputDirOption);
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
            if (entry.status == .failed) {
              failedRoutes.add(entry.route);
            }
          }
        } catch (_) {}
      }
      if (failedFile.existsSync()) {
        try {
          final json =
              jsonDecode(failedFile.readAsStringSync()) as Map<String, Object?>;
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
        effectiveExplicitRoutes.isNotEmpty ||
        filterPattern != null ||
        limit != null;

    visualDiffDir.createSync(recursive: true);

    if (serveOnly) {
      return await _startReviewServer(
        visualDiffDir: visualDiffDir,
        shouldOpen: shouldOpen,
      );
    }

    final runner = SnapshotRunner(
      backend: backend,
      customChromePath: backend == .chrome ? rendererPath : null,
      customObscuraPath: backend == .obscura ? rendererPath : null,
      concurrency: concurrency,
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
          visualDiffDir: visualDiffDir,
          baselineDir: baselineDir,
          isTargeted: isTargeted,
          explicitRoutes: effectiveExplicitRoutes,
          filterRegex: filterRegex,
          limit: limit,
          config: config,
          disableLimits: allRoutes,
          viewports: viewports,
          runner: runner,
        );
      } else if (useCurrentForBaseline) {
        return await _createBaselineFromCurrent(
          site: site,
          visualDiffDir: visualDiffDir,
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
        ) as Map<String, Object?>;
        for (final MapEntry(:key, :value) in json.entries) {
          baselineMetaMap[key] = HeaderMetadata.fromJson(
            value as Map<String, Object?>,
          );
        }
      } catch (_) {}
    }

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
    currentBuildDir.createSync(recursive: true);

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
        await Future.pause(const Duration(milliseconds: 100));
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
            ? {for (final viewport in viewports) viewport.name}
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
      await Future.any([sigint.first, ?sigterm?.first]);
      await reviewServer.close();
      print('\nReview server stopped.');
    }

    return 0;
  }

  Future<int> _createBaselineFromBranch({
    required Site site,
    required String fromBranch,
    required Directory visualDiffDir,
    required Directory baselineDir,
    required bool isTargeted,
    required List<String> explicitRoutes,
    required RegExp? filterRegex,
    required int? limit,
    VisualDiffConfig? config,
    bool disableLimits = false,
    required List<SnapshotViewport> viewports,
    required SnapshotRunner runner,
  }) async {
    final totalStopwatch = Stopwatch()..start();

    print('Creating a baseline from "$fromBranch"...');

    final worktree = await GitWorktree.create(
      repositoryRoot: repositoryRoot,
      baseRef: fromBranch,
    );

    try {
      print('Resolving dependencies for "$fromBranch"...');
      final pubGetStopwatch = Stopwatch()..start();
      final pubGetResult = await Process.run('dart', [
        'pub',
        'get',
      ], workingDirectory: worktree.directory.path);
      final pubGetElapsed = pubGetStopwatch.elapsed;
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
      final buildElapsed = buildStopwatch.elapsed;
      if (buildResult.exitCode != 0) {
        stderr.writeln(
          'Error: Could not build ${site.name} from "$fromBranch".\n'
          '${buildResult.stderr}',
        );
        return buildResult.exitCode;
      }

      final baselineBuildDir = Directory(
        path.join(worktree.directory.path, site.buildOutputDirectory),
      );
      if (!baselineBuildDir.existsSync()) {
        stderr.writeln(
          'Error: The build produced no output in ${baselineBuildDir.path}.',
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

      if (!isTargeted) {
        if (baselineDir.existsSync()) {
          baselineDir.deleteSync(recursive: true);
        }
        discardComparisonResults(visualDiffDir);
      }
      baselineDir.createSync(recursive: true);

      print('Starting the local server to capture baseline screenshots...');
      final server = await SnapshotServer.start(baselineBuildDir);
      final snapshotStopwatch = Stopwatch()..start();
      final savedFilenames = <String>{};
      try {
        await runner.captureSnapshots(
          server: server,
          routes: baselineRoutes,
          outputDirectory: baselineDir,
          viewports: viewports,
          buildDirectory: baselineBuildDir,
          onProgress: print,
          onSaved: savedFilenames.add,
        );
      } finally {
        if (isTargeted) {
          discardComparisonResults(visualDiffDir, filenames: savedFilenames);
        }
        await server.close();
      }
      final snapshotElapsed = snapshotStopwatch.elapsed;

      if (!_isBaselineComplete(
        capturedCount: savedFilenames.length,
        expectedCount: baselineRoutes.length * viewports.length,
      )) {
        return 1;
      }

      totalStopwatch.stop();

      print(
        'Saved baseline screenshots from "$fromBranch" to '
        '${baselineDir.path}.\n',
      );
      print('Baseline timing');
      print('  Total time:       ${_formatDuration(totalStopwatch.elapsed)}');
      print('  Dependencies:     ${_formatDuration(pubGetElapsed)}');
      print('  Site build:       ${_formatDuration(buildElapsed)}');
      print('  Screenshots:      ${_formatDuration(snapshotElapsed)}');
      print('');
      return 0;
    } finally {
      await worktree.cleanup(repositoryRoot: repositoryRoot);
    }
  }

  Future<int> _createBaselineFromCurrent({
    required Site site,
    required Directory visualDiffDir,
    required Directory baselineDir,
    required bool isTargeted,
    required List<String> explicitRoutes,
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
    currentBuildDir.createSync(recursive: true);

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
      await Future.pause(const Duration(milliseconds: 100));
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

    if (!isTargeted) {
      if (baselineDir.existsSync()) {
        baselineDir.deleteSync(recursive: true);
      }
      discardComparisonResults(visualDiffDir);
    }
    baselineDir.createSync(recursive: true);

    print('Starting the local server to capture baseline screenshots...');
    final server = await SnapshotServer.start(currentBuildDir);
    final snapshotStopwatch = Stopwatch()..start();
    final capturedRoutes = <String>{};
    final savedFilenames = <String>{};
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
        routeStream: routeStream.map((route) {
          capturedRoutes.add(route);
          return route;
        }),
        outputDirectory: baselineDir,
        viewports: viewports,
        buildDirectory: currentBuildDir,
        onProgress: print,
        onSaved: savedFilenames.add,
      );
    } finally {
      if (isTargeted) {
        discardComparisonResults(visualDiffDir, filenames: savedFilenames);
      }
      await server.close();
    }
    final snapshotElapsed = snapshotStopwatch.elapsed;

    final buildExitCode = await buildFuture;
    if (buildExitCode != 0) {
      stderr.writeln('Error: Site build failed with exit code $buildExitCode.');
      return buildExitCode;
    }

    if (!_isBaselineComplete(
      capturedCount: savedFilenames.length,
      expectedCount: capturedRoutes.length * viewports.length,
    )) {
      return 1;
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

  /// Whether a new baseline has all of its expected screenshots.
  ///
  /// Reports an error if screenshots are missing.
  static bool _isBaselineComplete({
    required int capturedCount,
    required int expectedCount,
  }) {
    // If the renderer can't start, it doesn't process any routes.
    if (capturedCount > 0 && capturedCount >= expectedCount) return true;
    stderr.writeln(
      capturedCount == 0
          ? 'Error: No baseline screenshots were captured.'
          : 'Error: The baseline is incomplete. '
                'Captured $capturedCount of $expectedCount screenshots.',
    );
    return false;
  }

  Future<int> _updateBaselineFromExistingSnapshots({
    required Site site,
    required Directory baselineDir,
    required Directory currentDir,
    required Directory diffOutputDir,
    required Directory visualDiffDir,
    required bool isTargeted,
    required List<String> explicitRoutes,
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

    baselineDir.createSync(recursive: true);

    final updatedFilenames = <String>{};
    if (isTargeted && explicitRoutes.isNotEmpty) {
      print('Updating the baseline for the selected routes...');
      for (final route in explicitRoutes) {
        for (final vp in viewports) {
          final filename = snapshotFileName(route, vp.name);
          final currentFile = File(path.join(currentDir.path, filename));
          if (currentFile.existsSync()) {
            currentFile.copySync(path.join(baselineDir.path, filename));
            updatedFilenames.add(filename);
          }
          final diffFile = File(path.join(diffOutputDir.path, filename));
          if (diffFile.existsSync()) {
            diffFile.deleteSync();
          }
        }
      }
      SiteContentHashes.copyHashes(
        updatedFilenames,
        from: currentDir,
        to: baselineDir,
      );
      print('Updated the baseline for the selected routes.');
    } else {
      print('Copying all current screenshots to the baseline...');
      for (final entity in currentDir.listSync()) {
        if (entity is File && entity.path.endsWith('.png')) {
          final filename = path.basename(entity.path);
          entity.copySync(path.join(baselineDir.path, filename));
          updatedFilenames.add(filename);
        }
      }
      _copyMetadata(
        {for (final name in updatedFilenames) parseSnapshotName(name).route},
        from: currentDir,
        to: baselineDir,
      );
      SiteContentHashes.copyHashes(
        updatedFilenames,
        from: currentDir,
        to: baselineDir,
      );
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
        // Other screenshots might be missing only because
        // the last comparison didn't include them.
        targetFilenames: updatedFilenames,
      );
    }

    return 0;
  }

  /// Copies the page metadata for [routes], keeping the metadata of others.
  static void _copyMetadata(
    Set<String> routes, {
    required Directory from,
    required Directory to,
  }) {
    Map<String, Object?> read(File file) {
      if (!file.existsSync()) return {};
      try {
        return jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      } catch (_) {
        return {};
      }
    }

    final source = read(File(path.join(from.path, 'metadata.json')));
    final targetFile = File(path.join(to.path, 'metadata.json'));
    final metadata = {
      ...read(targetFile),
      for (final route in routes) route: ?source[route],
    };
    const encoder = JsonEncoder.withIndent('  ');
    targetFile.writeAsStringSync(encoder.convert(metadata));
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
    return directory
        .listSync()
        .where((entity) => entity is File && entity.path.endsWith('.png'))
        .length;
  }

  static String _formatDuration(Duration d) {
    if (d.inMinutes >= 1) {
      final secs = (d.inMilliseconds % 60000) / 1000;
      return '${d.inMinutes} min ${secs.toStringAsFixed(1)} s';
    }
    return '${(d.inMilliseconds / 1000).toStringAsFixed(1)} s';
  }
}
