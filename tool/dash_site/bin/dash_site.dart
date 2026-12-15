// Copyright 2024 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:dash_site/dash_site.dart';
import 'package:dash_site_core/dash_site_core.dart';
import 'package:path/path.dart' as path;

Future<void> main(List<String> args) async {
  exit(
    await runDashSite(
      flutterDashSiteConfig,
      args,
      extraCommands: flutterExtraCommands,
      requiredRootSentinelDirectory: path.join('tool', 'dash_site'),
    ),
  );
}
