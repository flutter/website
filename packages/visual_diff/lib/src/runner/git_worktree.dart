// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:path/path.dart' as path;

/// A temporary Git worktree for building a site at a specific revision.
final class GitWorktree {
  /// The root directory of the worktree.
  final Directory directory;

  GitWorktree._(this.directory);

  /// Checks out [baseRef] in a temporary worktree.
  ///
  /// Throws a [StateError] if Git can't create the worktree.
  static Future<GitWorktree> create({
    required String repositoryRoot,
    String baseRef = 'main',
  }) async {
    final worktreeDir = Directory(
      path.join(
        Directory.systemTemp.path,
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

    return GitWorktree._(worktreeDir);
  }

  /// Removes this worktree and its directory.
  Future<void> cleanup({required String repositoryRoot}) async {
    print('Removing the temporary Git worktree...');
    try {
      await Process.run(
        'git',
        ['worktree', 'remove', '--force', directory.path],
        workingDirectory: repositoryRoot,
      );
    } catch (_) {}

    if (directory.existsSync()) {
      try {
        directory.deleteSync(recursive: true);
      } catch (_) {}
    }
  }
}
