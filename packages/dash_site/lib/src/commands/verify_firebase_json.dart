// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;

import '../config.dart';
import '../runner.dart';
import '../utils.dart';

/// Validates the site's `firebase.json` hosting and emulator settings.
final class VerifyFirebaseJsonCommand extends Command<int> {
  @override
  String get description =>
      "Verify the site's Firebase config is valid and "
      'meets the site standards.';

  @override
  String get name => 'verify-firebase-json';

  @override
  Future<int> run() async => verifyFirebaseConfigFile(
    File(
      path.join(
        verifiedRepositoryRoot(dashSiteConfig.rootSentinelPath),
        selectedSite.firebaseConfigPath,
      ),
    ),
    selectedSite,
    verifyEmulatorPort: dashSiteConfig.verifyFirebaseEmulatorPort,
  );
}

/// Validates the Firebase config in [firebaseFile] for [site].
///
/// Returns `0` if valid or `1` if any errors are found.
int verifyFirebaseConfigFile(
  File firebaseFile,
  SiteConfig site, {
  bool verifyEmulatorPort = true,
}) {
  if (!firebaseFile.existsSync()) {
    stderr.writeln(
      'Cannot find the ${site.name} Firebase config at ${firebaseFile.path}.',
    );
    return 1;
  }

  final Object? decodedConfig;
  try {
    decodedConfig = jsonDecode(firebaseFile.readAsStringSync());
  } on FormatException catch (e) {
    stderr.writeln(
      'Error: Failed to parse the ${site.name} Firebase config '
      'at ${firebaseFile.path}:',
    );
    stderr.writeln(e);
    return 1;
  }

  if (decodedConfig is! Map<String, Object?>) {
    stderr.writeln(
      'Error: The ${site.name} Firebase config at ${firebaseFile.path} '
      'must be a JSON object.',
    );
    return 1;
  }

  return verifyFirebaseConfig(
    decodedConfig,
    site,
    verifyEmulatorPort: verifyEmulatorPort,
  );
}

/// Validates parsed [firebaseConfig] JSON data for [site].
///
/// Returns `0` if valid or `1` if any errors are found.
int verifyFirebaseConfig(
  Map<String, Object?> firebaseConfig,
  SiteConfig site, {
  bool verifyEmulatorPort = true,
}) {
  final hostingConfig = firebaseConfig['hosting'];
  if (hostingConfig is! Map<String, Object?>) {
    stderr.writeln(
      'Error: The ${site.name} Firebase config is '
      "missing a valid 'hosting' object.",
    );
    return 1;
  }

  if (verifyEmulatorPort && !_verifyHostingEmulatorPort(firebaseConfig, site)) {
    return 1;
  }

  final redirects = hostingConfig['redirects'];
  if (redirects == null) {
    stdout.writeln(
      'There are no redirects specified in '
      'the ${site.name} Firebase config.',
    );
    return 0;
  }

  if (redirects is! List<Object?>) {
    stderr.writeln(
      "Error: The ${site.name} Firebase config 'hosting.redirects' "
      'entry is not a list.',
    );
    return 1;
  }

  if (redirects.isEmpty) {
    stdout.writeln('The ${site.name} Firebase config looks good!');
    return 0;
  }

  final sources = <String>{};
  var duplicatesFound = 0;

  for (final redirect in redirects) {
    if (redirect is! Map<String, Object?>) {
      stderr.writeln(
        'Error: Each redirect in the ${site.name} Firebase config must be '
        "a map containing a 'source' or 'regex' field.",
      );
      return 1;
    }

    final source = redirect['source'] ?? redirect['regex'];
    if (source == null) {
      stderr.writeln(
        'Error: The ${site.name} Firebase config has a '
        "redirect missing a 'source' or 'regex'.",
      );
      return 1;
    }

    if (source is! String || source.isEmpty) {
      stderr.writeln(
        'Error: The ${site.name} Firebase config has a '
        "redirect with an invalid or empty 'source' or 'regex'.",
      );
      return 1;
    }

    final destination = redirect['destination'];
    if (destination == null) {
      stderr.writeln(
        'Error: The ${site.name} Firebase config has a '
        "redirect missing a 'destination'.",
      );
      return 1;
    }

    if (destination is! String || destination.isEmpty) {
      stderr.writeln(
        'Error: The ${site.name} Firebase config has a '
        "redirect with an invalid or empty 'destination'.",
      );
      return 1;
    }

    if (sources.contains(source)) {
      stderr.writeln(
        'Error: The ${site.name} Firebase config has multiple '
        'redirects with the same source: $source',
      );
      duplicatesFound++;
    } else {
      sources.add(source);
    }
  }

  if (duplicatesFound > 0) {
    return 1;
  }

  stdout.writeln('The ${site.name} Firebase config looks good!');
  return 0;
}

bool _verifyHostingEmulatorPort(
  Map<String, Object?> firebaseConfig,
  SiteConfig site,
) {
  final emulatorsConfig = firebaseConfig['emulators'];
  if (emulatorsConfig is! Map<String, Object?>) {
    stderr.writeln(
      'Error: The ${site.name} Firebase config is '
      "missing a valid top-level 'emulators' object.",
    );
    return false;
  }

  final hostingEmulatorConfig = emulatorsConfig['hosting'];
  if (hostingEmulatorConfig is! Map<String, Object?>) {
    stderr.writeln(
      'Error: The ${site.name} Firebase config is '
      "missing a valid 'emulators.hosting' object.",
    );
    return false;
  }

  final port = hostingEmulatorConfig['port'];
  if (port is! int || port != site.firebaseEmulatorPort) {
    stderr.writeln(
      'Error: The ${site.name} Firebase config must set '
      "'emulators.hosting.port' to ${site.firebaseEmulatorPort}.",
    );
    return false;
  }

  return true;
}
