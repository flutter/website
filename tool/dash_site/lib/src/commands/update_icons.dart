// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as path;

import '../utils.dart';

/// A command to download Material Symbols Outlined SVG icons, extract the path
/// data, and generate the Dart symbol data file for server-side prerendering.
final class UpdateIconsCommand extends Command<int> {
  UpdateIconsCommand() {
    argParser.addOption(
      'weight',
      abbr: 'w',
      defaultsTo: '600',
      allowed: ['100', '200', '300', '400', '500', '600', '700'],
      help: 'The stroke weight of Material Symbols to download (default: 600).',
    );
  }

  @override
  String get name => 'update-icons';

  @override
  String get description =>
      'Download Material Symbols Outlined SVGs into a temporary directory and '
      'generate the Dart symbol data file with all icons.';

  @override
  Future<int> run() async {
    final weight = argResults?['weight'] as String? ?? '600';
    final registryUrl =
        'https://registry.npmjs.org/@material-symbols/svg-$weight/latest';

    final client = HttpClient();
    client.userAgent = 'FlutterWebsiteTool/1.0';

    final tempDir = Directory.systemTemp.createTempSync('material_symbols_');
    stdout.writeln('Using temporary directory: ${tempDir.path}');

    try {
      stdout.writeln(
        'Resolving Material Symbols SVGs package (weight: $weight)...',
      );
      final tarballUrl = await _resolveTarballUrl(client, registryUrl);
      stdout.writeln('Downloading tarball from $tarballUrl...');

      final tarballFile = File(path.join(tempDir.path, 'symbols.tgz'));
      await _downloadFile(client, tarballUrl, tarballFile);

      stdout.writeln('Extracting icons archive...');
      final tarResult = Process.runSync('tar', [
        '-xzf',
        tarballFile.path,
        '-C',
        tempDir.path,
      ]);

      if (tarResult.exitCode != 0) {
        stderr.writeln('Failed to extract tarball: ${tarResult.stderr}');
        return tarResult.exitCode;
      }

      final outlinedDir = Directory(
        path.join(tempDir.path, 'package', 'outlined'),
      );

      if (!outlinedDir.existsSync()) {
        stderr.writeln('Outlined icon directory not found in tarball.');
        return 1;
      }

      stdout.writeln('Parsing SVG path data for outlined icons...');
      final outlinedPaths = <String, String>{};
      final outlinedFilledPaths = <String, String>{};
      final allIcons = <String>{};

      _processIconDirectory(
        outlinedDir,
        outlinedPaths,
        outlinedFilledPaths,
        allIcons,
      );

      stdout.writeln('Successfully parsed ${allIcons.length} unique icons.');

      final siteSharedLib = path.join(
        repositoryRoot,
        'packages',
        'site_shared',
        'lib',
      );
      final dartFilePath = path.join(
        siteSharedLib,
        'src',
        'material_symbols_data.dart',
      );

      stdout.writeln('Generating $dartFilePath...');
      _generateDartFile(
        dartFilePath,
        allIcons,
        outlinedPaths,
        outlinedFilledPaths,
        weight,
      );

      stdout.writeln('Completed generating $dartFilePath.');
      return 0;
    } finally {
      client.close();
      if (tempDir.existsSync()) {
        stdout.writeln('Cleaning up temporary directory...');
        tempDir.deleteSync(recursive: true);
      }
    }
  }

  /// Resolves the latest tarball URL from the npm registry.
  Future<String> _resolveTarballUrl(
    HttpClient client,
    String registryUrl,
  ) async {
    final request = await client.getUrl(Uri.parse(registryUrl));
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw StateError(
        'Failed to fetch package metadata: HTTP ${response.statusCode}',
      );
    }
    final content = await response.transform(utf8.decoder).join();
    final json = jsonDecode(content) as Map<String, Object?>;
    final dist = json['dist'] as Map<String, Object?>?;
    final tarball = dist?['tarball'] as String?;
    if (tarball == null) {
      throw StateError('Tarball URL not found in package metadata.');
    }
    return tarball;
  }

  /// Downloads a file from [url] to [destination].
  Future<void> _downloadFile(
    HttpClient client,
    String url,
    File destination,
  ) async {
    final request = await client.getUrl(Uri.parse(url));
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw StateError('Download failed: HTTP ${response.statusCode}');
    }
    final sink = destination.openWrite();
    await response.pipe(sink);
  }

  /// Processes all `.svg` files in [dir] and populates the path maps.
  void _processIconDirectory(
    Directory dir,
    Map<String, String> baseMap,
    Map<String, String> fillMap,
    Set<String> allIcons,
  ) {
    final pathRegex = RegExp(r'<path\s+[^>]*d="([^"]+)"');

    for (final entity in dir.listSync()) {
      if (entity is! File || !entity.path.endsWith('.svg')) continue;
      final fileName = path.basename(entity.path);
      final isFill = fileName.endsWith('-fill.svg');
      final iconName = isFill
          ? fileName.substring(0, fileName.length - '-fill.svg'.length)
          : fileName.substring(0, fileName.length - '.svg'.length);

      final content = entity.readAsStringSync();
      final matches = pathRegex.allMatches(content).toList();
      if (matches.isEmpty) continue;
      final d = matches
          .map((m) => m.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim())
          .join(' ');

      allIcons.add(iconName);
      if (isFill) {
        fillMap[iconName] = d;
      } else {
        baseMap[iconName] = d;
      }
    }
  }

  /// Generates the Dart source file containing all symbol path data.
  void _generateDartFile(
    String filePath,
    Set<String> allIcons,
    Map<String, String> outlinedPaths,
    Map<String, String> outlinedFilledPaths,
    String weight,
  ) {
    final buffer = StringBuffer();
    buffer.writeln('''
// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// GENERATED FILE - DO NOT EDIT MANUALLY.
// Generated by `dart run dash_site update-icons --weight=$weight`.

// ignore_for_file: lines_longer_than_80_chars

/// Returns the SVG path data for the specified Material Symbol [name],
/// or `null` if the symbol was not found.
String? getMaterialSymbolPath(
  String name, {
  bool filled = false,
}) {
  if (filled) {
    return _outlinedFilled[name] ?? _outlined[name];
  }
  return _outlined[name];
}

/// All available Material Symbol names.
const Set<String> availableMaterialSymbols = {''');

    for (final icon in allIcons.toList()..sort()) {
      buffer.writeln("  '$icon',");
    }
    buffer.writeln('};');
    buffer.writeln();

    void writeMap(String name, Map<String, String> map) {
      buffer.writeln('const Map<String, String> $name = {');
      final sortedKeys = map.keys.toList()..sort();
      for (final key in sortedKeys) {
        final d = map[key]!.replaceAll('\\', '\\\\').replaceAll("'", "\\'");
        buffer.writeln("  '$key': '$d',");
      }
      buffer.writeln('};');
      buffer.writeln();
    }

    writeMap('_outlined', outlinedPaths);
    writeMap('_outlinedFilled', outlinedFilledPaths);

    File(filePath).writeAsStringSync('${buffer.toString().trimRight()}\n');
  }
}
