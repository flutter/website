// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:crypto/crypto.dart';

/// A URL-safe, truncated SHA-256 hash of the built asset's [bytes].
String assetContentHash(List<int> bytes) =>
    base64Url.encode(sha256.convert(bytes).bytes).substring(0, 12);
