// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import '../models/header_metadata.dart';

/// Reads the page metadata in [file], keyed by route.
Map<String, HeaderMetadata> readMetadataFile(File file) {
  final metadata = <String, HeaderMetadata>{};
  if (!file.existsSync()) return metadata;
  try {
    final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    for (final MapEntry(:key, :value) in json.entries) {
      metadata[key] = HeaderMetadata.fromJson(value as Map<String, Object?>);
    }
  } catch (_) {}
  return metadata;
}
