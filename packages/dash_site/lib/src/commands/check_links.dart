// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:linkcheck/linkcheck.dart' as linkcheck show run;
import 'package:path/path.dart' as path;

import '../config.dart';
import '../firebase.dart';
import '../runner.dart';
import '../utils.dart';

/// Verifies internal and optional external links via the Firebase emulator.
final class CheckLinksCommand extends Command<int> {
  static const String _externalFlag = 'external';

  /// Creates the `check-links` command.
  CheckLinksCommand() {
    argParser.addFlag(
      _externalFlag,
      abbr: 'e',
      defaultsTo: false,
      help: 'Verify external links as well.',
    );
  }

  @override
  String get description => 'Verify all links between pages on the site work.';

  @override
  String get name => 'check-links';

  @override
  Future<int> run() => _checkLinks(
    config: dashSiteConfig,
    site: selectedSite,
    checkExternal: argResults.get<bool>(_externalFlag, false),
  );
}

/// The path from root where the linkcheck skip list lives.
final String _skipFilePath = path.join(
  'tool',
  'config',
  'linkcheck-skip-list.txt',
);

Future<int> _checkLinks({
  required DashSiteConfig config,
  required SiteConfig site,
  bool checkExternal = false,
}) async {
  final root = verifiedRepositoryRoot(config.rootSentinelPath);
  final emulatorPort = site.firebaseEmulatorPort;

  if (await _isPortInUse(emulatorPort)) {
    stderr.writeln(
      'Error: Port $emulatorPort is already in use! '
      'Are you running the emulator elsewhere?',
    );
    return 1;
  }

  final firebaseToolsVersion = await validateFirebaseCli();
  if (firebaseToolsVersion == null) {
    return 1;
  }

  print(
    'Using firebase-tools $firebaseToolsVersion to start the '
    'Firebase hosting emulator asynchronously...',
  );
  final firebaseConfigDirectory = path.join(
    root,
    site.firebaseWorkingDirectory,
  );
  final firebaseConfigFileName = path.relative(
    path.join(root, site.firebaseConfigPath),
    from: firebaseConfigDirectory,
  );
  final emulatorProcess = await Process.start(
    firebaseCliExecutable,
    [
      'emulators:start',
      '--only',
      'hosting',
      '--project',
      site.defaultFirebaseProjectId,
      '--config',
      firebaseConfigFileName,
      '--log-verbosity',
      'QUIET',
    ],
    workingDirectory: firebaseConfigDirectory,
    mode: ProcessStartMode.inheritStdio,
  );

  print('Connecting to the emulator...');
  await Future<void>.delayed(const Duration(seconds: 8));

  try {
    if (!(await _isPortInUse(emulatorPort))) {
      stderr.writeln('Error: The Firebase hosting emulator did not start!');
      return 1;
    }

    try {
      final result = await linkcheck.run([
        ':$emulatorPort',
        '--skip-file',
        path.join(root, _skipFilePath),
        if (checkExternal) 'external',
      ], stdout);
      await Future<void>.delayed(const Duration(seconds: 1));
      return result;
    } catch (e, stackTrace) {
      stderr.writeln('Error: linkcheck failed to execute properly!');
      stderr.writeln(e);
      stderr.writeln(stackTrace);
      return 1;
    }
  } finally {
    print('Shutting down Firebase hosting emulator...');
    emulatorProcess.kill(ProcessSignal.sigterm);
    await emulatorProcess.exitCode.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        emulatorProcess.kill(ProcessSignal.sigkill);
        return -1;
      },
    );
  }
}

/// Checks if [port] is currently in use on localhost.
Future<bool> _isPortInUse(int port) async {
  try {
    final socket = await Socket.connect(
      InternetAddress.loopbackIPv4,
      port,
      timeout: const Duration(seconds: 2),
    );
    await socket.close();
    return true;
  } on SocketException {
    return false;
  }
}
