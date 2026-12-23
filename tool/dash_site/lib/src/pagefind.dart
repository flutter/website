// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;

import 'sites.dart';
import 'utils.dart';

const String _pagefindVersion = '1.6.0';

final class _PagefindAsset {
  const _PagefindAsset({required this.archiveName, required this.sha256});

  final String archiveName;
  final String sha256;

  String get downloadUrl =>
      'https://github.com/Pagefind/pagefind/releases/download/'
      'v$_pagefindVersion/$archiveName';
}

const Map<String, _PagefindAsset> _assetsByTarget = {
  'macos_arm64': _PagefindAsset(
    archiveName: 'pagefind-v$_pagefindVersion-aarch64-apple-darwin.tar.gz',
    sha256: '43f17bec7ad55947f06c8f9689a1ac2c5d1ea7c96294bceaa3cc4e7152c1cf55',
  ),
  'macos_x64': _PagefindAsset(
    archiveName: 'pagefind-v$_pagefindVersion-x86_64-apple-darwin.tar.gz',
    sha256: '2459b1ab8b5d27375a4aedf856f1d6060e5508d18a769238d672c07eaca2fe96',
  ),
  'linux_arm64': _PagefindAsset(
    archiveName:
        'pagefind-v$_pagefindVersion-aarch64-unknown-linux-musl.tar.gz',
    sha256: 'ad286f25e3109a2c6c740bb46998f75e1eae93df41f64c4699f0c2bc8db101ce',
  ),
  'linux_x64': _PagefindAsset(
    archiveName: 'pagefind-v$_pagefindVersion-x86_64-unknown-linux-musl.tar.gz',
    sha256: '004d40c9a644c995dadc42b8031196c6f17e7a6dacf9a6c15c63286dd6ead5f2',
  ),
  'windows_arm64': _PagefindAsset(
    archiveName: 'pagefind-v$_pagefindVersion-aarch64-pc-windows-msvc.tar.gz',
    sha256: '579c02beb9c98edc096b30bb226566847c5779b1c0f4b3071286603552e236a0',
  ),
  'windows_x64': _PagefindAsset(
    archiveName: 'pagefind-v$_pagefindVersion-x86_64-pc-windows-msvc.tar.gz',
    sha256: '11fc76e8efec23bae11b7100fbf596438b59cc6da2097cf63f3a8ced3802f270',
  ),
};

String? _detectTargetKey() {
  final version = Platform.version;
  final match = RegExp(r'on "([^"]+)"$').firstMatch(version);
  if (match != null) {
    final target = match.group(1)!;
    if (_assetsByTarget.containsKey(target)) return target;
  }

  if (Platform.isMacOS) return 'macos_arm64';
  if (Platform.isLinux) return 'linux_x64';
  if (Platform.isWindows) return 'windows_x64';
  return null;
}

/// Ensures the pinned Pagefind binary is available locally and returns its
/// path.
///
/// Respects `PAGEFIND_BIN` if set; otherwise downloads and SHA-256 verifies
/// the prebuilt release binary into `.dart_tool/pagefind/<version>/`.
Future<String> ensurePagefindInstalled() async {
  final envPath = Platform.environment['PAGEFIND_BIN'];
  if (envPath != null && envPath.isNotEmpty) {
    return envPath;
  }

  final targetKey = _detectTargetKey();
  final asset = targetKey == null ? null : _assetsByTarget[targetKey];
  if (asset == null) {
    throw UnsupportedError(
      'Unsupported platform for automatic Pagefind download: '
      '${Platform.operatingSystem} (${Platform.version}). '
      'Set PAGEFIND_BIN to a local pagefind executable.',
    );
  }

  final executableName = Platform.isWindows ? 'pagefind.exe' : 'pagefind';
  final cacheDir = Directory(
    path.join(repositoryRoot, '.dart_tool', 'pagefind', _pagefindVersion),
  );
  final binaryFile = File(path.join(cacheDir.path, executableName));
  if (binaryFile.existsSync()) {
    return binaryFile.path;
  }

  stdout.writeln('Downloading Pagefind v$_pagefindVersion for $targetKey...');
  final response = await http.get(Uri.parse(asset.downloadUrl));
  if (response.statusCode != 200) {
    throw HttpException(
      'Failed to download Pagefind (${response.statusCode}): '
      '${asset.downloadUrl}',
    );
  }

  final digest = sha256.convert(response.bodyBytes).toString();
  if (digest != asset.sha256) {
    throw StateError(
      'SHA-256 mismatch for ${asset.archiveName}: '
      'expected ${asset.sha256}, got $digest.',
    );
  }

  final tarBytes = const GZipDecoder().decodeBytes(response.bodyBytes);
  final archive = TarDecoder().decodeBytes(tarBytes);

  cacheDir.createSync(recursive: true);
  var extracted = false;
  for (final file in archive) {
    if (file.isFile && path.basename(file.name) == executableName) {
      binaryFile.writeAsBytesSync(file.content as List<int>);
      extracted = true;
      break;
    }
  }

  if (!extracted) {
    throw StateError(
      'Could not find $executableName inside ${asset.archiveName}.',
    );
  }

  if (!Platform.isWindows) {
    final chmod = Process.runSync('chmod', ['+x', binaryFile.path]);
    if (chmod.exitCode != 0) {
      throw ProcessException('chmod', [
        '+x',
        binaryFile.path,
      ], '${chmod.stderr}');
    }
  }

  return binaryFile.path;
}

/// Builds the Pagefind search index for [site] inside
/// [buildOutputDirectoryPath].
Future<int> buildPagefindIndex(
  Site site,
  String buildOutputDirectoryPath,
) async {
  groupStart('Building Pagefind search index for ${site.name}');
  try {
    _applyHeadingPagefindWeightsToDirectory(buildOutputDirectoryPath);
    final pagefindPath = await ensurePagefindInstalled();
    final process = await Process.start(pagefindPath, [
      '--site',
      buildOutputDirectoryPath,
      '--output-subdir',
      'pagefind',
    ], mode: ProcessStartMode.inheritStdio);
    return await process.exitCode;
  } finally {
    groupEnd();
  }
}

final RegExp _pagefindBodyTagPattern = RegExp(
  r'<[^>]*\bdata-pagefind-body\b[^>]*>',
  caseSensitive: false,
);
final RegExp _pagefindWeightAttrPattern = RegExp(
  r'\bdata-pagefind-weight="([\d.]+)"',
  caseSensitive: false,
);
final RegExp _ignoredHtmlBlockPattern = RegExp(
  r'<(pre|script|style|textarea)\b[^>]*>[\s\S]*?</\1>',
  caseSensitive: false,
);
final RegExp _headingOpenTagPattern = RegExp(
  r'<h([1-6])(?![^>]*\bdata-pagefind-(?:weight|ignore)\b)([^>]*)>',
  caseSensitive: false,
);
final RegExp _titleMetaSpanPattern = RegExp(
  r'<span(?![^>]*\bdata-pagefind-weight\b)([^>]*\bdata-pagefind-meta="title"[^>]*)>',
  caseSensitive: false,
);

const List<double> _headingWeightMultipliers = [
  10.0, // h1
  7.0, // h2
  5.5, // h3
  4.0, // h4
  3.0, // h5
  2.0, // h6
];

/// Scales heading (`<h1>`–`<h6>`) and title weights proportionally to each
/// page's `data-pagefind-weight` so Pagefind preserves heading hierarchy on
/// down-weighted sections and ranks title/heading matches above body text.
void _applyHeadingPagefindWeightsToDirectory(String outputDirectoryPath) {
  final dir = Directory(outputDirectoryPath);
  if (!dir.existsSync()) return;

  for (final entity in dir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.html')) continue;
    final html = entity.readAsStringSync();
    final updated = _applyHeadingPagefindWeights(html);
    if (updated != null) {
      entity.writeAsStringSync(updated);
    }
  }
}

String? _applyHeadingPagefindWeights(String html) {
  final bodyTagMatch = _pagefindBodyTagPattern.firstMatch(html);
  if (bodyTagMatch == null) return null;

  final weightMatch = _pagefindWeightAttrPattern.firstMatch(
    bodyTagMatch.group(0)!,
  );
  final pageWeight = weightMatch != null
      ? (double.tryParse(weightMatch.group(1)!) ?? 1.0)
      : 1.0;

  String formatWeight(double value) {
    final clamped = value.clamp(0.05, 10.0);
    return clamped.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  String transformSegment(String segment) {
    var result = segment.replaceAllMapped(_headingOpenTagPattern, (match) {
      final level = int.parse(match.group(1)!);
      final attrs = match.group(2)!;
      final weight = formatWeight(
        _headingWeightMultipliers[level - 1] * pageWeight,
      );
      return '<h$level$attrs data-pagefind-weight="$weight">';
    });
    result = result.replaceAllMapped(_titleMetaSpanPattern, (match) {
      final attrs = match.group(1)!;
      final weight = formatWeight(10.0 * pageWeight);
      return '<span$attrs data-pagefind-weight="$weight">';
    });
    return result;
  }

  final buffer = StringBuffer();
  var cursor = 0;
  for (final ignored in _ignoredHtmlBlockPattern.allMatches(html)) {
    if (ignored.start > cursor) {
      buffer.write(transformSegment(html.substring(cursor, ignored.start)));
    }
    buffer.write(ignored.group(0));
    cursor = ignored.end;
  }
  if (cursor < html.length) {
    buffer.write(transformSegment(html.substring(cursor)));
  }

  final updated = buffer.toString();
  return updated == html ? null : updated;
}
