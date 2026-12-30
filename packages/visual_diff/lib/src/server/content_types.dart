// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:path/path.dart' as path;

/// The content type for [filePath] based on its extension.
ContentType contentTypeForPath(String filePath) =>
    _contentTypes[path.extension(filePath).toLowerCase()] ?? ContentType.binary;

final Map<String, ContentType> _contentTypes = {
  '.html': ContentType.html,
  '.css': ContentType('text', 'css', charset: 'utf-8'),
  '.js': ContentType('application', 'javascript', charset: 'utf-8'),
  '.mjs': ContentType('application', 'javascript', charset: 'utf-8'),
  '.json': ContentType.json,
  '.txt': ContentType.text,
  '.xml': ContentType('application', 'xml', charset: 'utf-8'),
  '.wasm': ContentType('application', 'wasm'),
  '.png': ContentType('image', 'png'),
  '.jpg': ContentType('image', 'jpeg'),
  '.jpeg': ContentType('image', 'jpeg'),
  '.gif': ContentType('image', 'gif'),
  '.svg': ContentType('image', 'svg+xml'),
  '.webp': ContentType('image', 'webp'),
  '.avif': ContentType('image', 'avif'),
  '.ico': ContentType('image', 'x-icon'),
  '.mp4': ContentType('video', 'mp4'),
  '.webm': ContentType('video', 'webm'),
  '.woff': ContentType('font', 'woff'),
  '.woff2': ContentType('font', 'woff2'),
  '.ttf': ContentType('font', 'ttf'),
};
