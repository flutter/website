// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:path/path.dart' as path;

/// A temporary Git worktree for building a site at a specific revision.
final class GitWorktree {
  final Directory directory;
  final String baseRef;

  GitWorktree._(this.directory, this.baseRef);

  /// Checks out [baseRef] in a temporary worktree and resolves dependencies.
  static Future<GitWorktree> create({
    required String repositoryRoot,
    String baseRef = 'main',
  }) async {
    final systemTemp = Directory.systemTemp;
    final worktreeDir = Directory(
      path.join(
        systemTemp.path,
        'flutter_website_baseline_${DateTime.now().millisecondsSinceEpoch}',
      ),
    );

    print('Creating a temporary Git worktree for "$baseRef"...');
    final addResult = await Process.run(
      'git',
      ['worktree', 'add', '--detach', worktreeDir.path, baseRef],
      workingDirectory: repositoryRoot,
    );

    if (addResult.exitCode != 0) {
      throw StateError(
        'Could not create a Git worktree for "$baseRef".\n${addResult.stderr}',
      );
    }

    print('Resolving Dart packages in the temporary worktree...');
    final pubResult = await Process.run(
      Platform.resolvedExecutable,
      ['pub', 'get'],
      workingDirectory: worktreeDir.path,
    );

    if (pubResult.exitCode != 0) {
      await _cleanupWorktree(repositoryRoot, worktreeDir);
      throw StateError(
        'Could not run "dart pub get" in the temporary worktree.\n'
        '${pubResult.stderr}',
      );
    }

    return GitWorktree._(worktreeDir, baseRef);
  }

  /// Builds [siteName] in this worktree with `dash_site`.
  Future<void> buildSiteInWorktree({
    required String siteName,
  }) async {
    print('Building $siteName from "$baseRef"...');
    final buildProcess = await Process.start(
      Platform.resolvedExecutable,
      ['run', 'dash_site', '--site=$siteName', 'build'],
      workingDirectory: directory.path,
      mode: ProcessStartMode.inheritStdio,
    );
    final buildExitCode = await buildProcess.exitCode;

    if (buildExitCode != 0) {
      throw StateError(
        'The build for $siteName at "$baseRef" failed '
        'with exit code $buildExitCode.',
      );
    }
  }

  /// Removes the temporary Git worktree and its directory.
  Future<void> cleanup({required String repositoryRoot}) async {
    await _cleanupWorktree(repositoryRoot, directory);
  }

  static Future<void> _cleanupWorktree(
    String repositoryRoot,
    Directory worktreeDir,
  ) async {
    print('Removing the temporary Git worktree...');
    try {
      await Process.run(
        'git',
        ['worktree', 'remove', '--force', worktreeDir.path],
        workingDirectory: repositoryRoot,
      );
    } catch (_) {}

    if (worktreeDir.existsSync()) {
      try {
        worktreeDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  }
}
