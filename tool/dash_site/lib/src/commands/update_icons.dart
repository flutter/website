// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:dash_site_core/dash_site_core.dart';
import 'package:path/path.dart' as path;
import 'package:xml/xml.dart';

/// A command to download Material Symbols Outlined SVG icons from
/// `google/material-design-icons`, extract the path data, and generate the
/// Dart symbol data file and license notice.
final class UpdateIconsCommand extends Command<int> {
  UpdateIconsCommand() {
    argParser.addOption(
      'weight',
      abbr: 'w',
      defaultsTo: '400',
      allowed: ['100', '200', '300', '400', '500', '600', '700'],
      help: 'The stroke weight of Material Symbols to download (default: 400).',
    );
  }

  static const String _repoUrl =
      'https://github.com/google/material-design-icons.git';

  @override
  String get name => 'update-icons';

  @override
  String get description =>
      'Download Material Symbols Outlined SVGs from google/material-design-icons '
      'and generate the Dart symbol data file for supported icons.';

  @override
  Future<int> run() async {
    final weight = argResults?['weight'] as String? ?? '400';
    final tempDir = Directory.systemTemp.createTempSync('material_symbols_');
    stdout.writeln('Using temporary directory: ${tempDir.path}');

    try {
      final outlinedSuffix = weight == '400'
          ? '24px.svg'
          : 'wght${weight}_24px.svg';
      final filledSuffix = weight == '400'
          ? 'fill1_24px.svg'
          : 'wght${weight}fill1_24px.svg';

      stdout.writeln(
        'Cloning $_repoUrl (weight: $weight) via sparse checkout...',
      );
      _runGit([
        'clone',
        '--depth',
        '1',
        '--filter=blob:none',
        '--no-checkout',
        _repoUrl,
        tempDir.path,
      ]);
      _runGit(['-C', tempDir.path, 'sparse-checkout', 'init', '--no-cone']);
      _runGit([
        '-C',
        tempDir.path,
        'sparse-checkout',
        'set',
        '/LICENSE',
        '/symbols/web/*/materialsymbolsoutlined/*_$outlinedSuffix',
        '/symbols/web/*/materialsymbolsoutlined/*_$filledSuffix',
      ]);
      _runGit(['-C', tempDir.path, 'checkout']);

      final commitSha = _runGit(['-C', tempDir.path, 'rev-parse', 'HEAD'])
          .trim();
      stdout.writeln('Checked out commit $commitSha.');

      final webSymbolsDir = Directory(
        path.join(tempDir.path, 'symbols', 'web'),
      );
      if (!webSymbolsDir.existsSync()) {
        stderr.writeln('symbols/web directory not found in repository.');
        return 1;
      }

      final siteSharedLib = path.join(
        repositoryRoot,
        'packages',
        'site_shared',
        'lib',
      );

      final sourceLicense = File(path.join(tempDir.path, 'LICENSE'));
      if (!sourceLicense.existsSync()) {
        stderr.writeln('LICENSE file not found in repository.');
        return 1;
      }
      final targetLicensePath = path.join(
        siteSharedLib,
        'assets',
        'material-symbols.txt',
      );
      File(targetLicensePath)
        ..createSync(recursive: true)
        ..writeAsStringSync(sourceLicense.readAsStringSync());
      stdout.writeln('Copied license to $targetLicensePath.');

      stdout.writeln('Parsing SVG path data for outlined icons...');
      final outlinedPaths = <String, String>{};
      final outlinedFilledPaths = <String, String>{};

      _processSymbolsDirectory(
        webSymbolsDir,
        outlinedSuffix: outlinedSuffix,
        filledSuffix: filledSuffix,
        baseMap: outlinedPaths,
        fillMap: outlinedFilledPaths,
      );

      stdout.writeln(
        'Parsed ${outlinedPaths.length} supported outlined icons.',
      );

      final dartFilePath = path.join(
        siteSharedLib,
        'src',
        'icon',
        'material_symbols_data.dart',
      );

      stdout.writeln('Generating $dartFilePath...');
      _generateDartFile(
        dartFilePath,
        outlinedPaths,
        outlinedFilledPaths,
        weight: weight,
        commitSha: commitSha,
      );

      stdout.writeln('Completed generating $dartFilePath.');
      return 0;
    } finally {
      if (tempDir.existsSync()) {
        stdout.writeln('Cleaning up temporary directory...');
        tempDir.deleteSync(recursive: true);
      }
    }
  }

  String _runGit(List<String> args) {
    final result = Process.runSync('git', args);
    if (result.exitCode != 0) {
      throw ProcessException(
        'git',
        args,
        '${result.stderr}'.trim(),
        result.exitCode,
      );
    }
    return result.stdout as String;
  }

  /// Processes all icon subdirectories in [webSymbolsDir].
  void _processSymbolsDirectory(
    Directory webSymbolsDir, {
    required String outlinedSuffix,
    required String filledSuffix,
    required Map<String, String> baseMap,
    required Map<String, String> fillMap,
  }) {
    for (final entity in webSymbolsDir.listSync()) {
      if (entity is! Directory) continue;
      final iconName = path.basename(entity.path);
      final outlinedDir = path.join(entity.path, 'materialsymbolsoutlined');

      final outlinedFile = File(
        path.join(outlinedDir, '${iconName}_$outlinedSuffix'),
      );
      if (_readPathData(outlinedFile) case final data?) {
        baseMap[iconName] = data;
      }

      final filledFile = File(
        path.join(outlinedDir, '${iconName}_$filledSuffix'),
      );
      if (_readPathData(filledFile) case final data?) {
        fillMap[iconName] = data;
      }
    }
  }

  /// Returns the path data from [svgFile], or `null` if the variant is skipped.
  ///
  /// Skips missing files silently and reports SVGs that
  /// lack a path in the supported view box.
  String? _readPathData(File svgFile) {
    if (!svgFile.existsSync()) return null;
    final data = materialSymbolPathFromSvg(svgFile.readAsStringSync());
    if (data == null) {
      stdout.writeln(
        'Skipping ${path.basename(svgFile.path)}: '
        'expected a path in the 0 -960 960 960 view box.',
      );
    }
    return data;
  }

  /// Generates the Dart source file containing supported symbol path data.
  void _generateDartFile(
    String filePath,
    Map<String, String> outlinedPaths,
    Map<String, String> outlinedFilledPaths, {
    required String weight,
    required String commitSha,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('''
// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// GENERATED FILE - DO NOT EDIT MANUALLY.
// Generated by `dart run dash_site update-icons --weight=$weight`
// from $_repoUrl at commit $commitSha.
//
// SVG geometry derived from Google's Apache-2.0 licensed Material Symbols.
// License can be found at: lib/assets/material-symbols.txt

// ignore_for_file: constant_identifier_names, lines_longer_than_80_chars
// dart format off

import 'package:jaspr/jaspr.dart';

import 'icon_data.dart';

/// Material Symbols icon definitions (weight $weight, outlined and filled).
///
/// Access icons via their static properties (for example,
/// `MaterialSymbols.search`) so unused icons can be tree-shaken.
/// For dynamic lookups by string name, use [MaterialSymbols.byName]
/// or [MaterialSymbols.tryByName].
abstract final class MaterialSymbols {''');

    final sortedIcons = {
      ...outlinedPaths.keys,
      ...outlinedFilledPaths.keys,
    }.toList()..sort();
    final byNameEntries = <String, String>{};
    final usedIdentifiers = <String>{'byName', 'tryByName'};

    void writeIcon(String name, String pathData) {
      var identifier = _toDartIdentifier(name);
      while (!usedIdentifiers.add(identifier)) {
        identifier = '${identifier}_';
      }
      byNameEntries[name] = identifier;
      buffer.writeln(
        '  static const IconData $identifier = '
        "IconData('${_escapeDartString(pathData)}');",
      );
    }

    for (final icon in sortedIcons) {
      final outlined = outlinedPaths[icon];
      if (outlined != null) writeIcon(icon, outlined);

      final filled = outlinedFilledPaths[icon];
      if (filled != null && filled != outlined) {
        writeIcon('${icon}_filled', filled);
      }
    }

    buffer.writeln('''

  /// Looks up a Material Symbol by its canonical [name].
  ///
  /// When [filled] is `true`, returns the filled variant if available,
  /// falling back to the outlined variant.
  ///
  /// Throws an [ArgumentError] if [name] isn't found.
  /// To return `null` instead, use [tryByName].
  ///
  /// Only supported on the server/VM; throws [UnsupportedError] on the web so
  /// unused icons can be tree-shaken from client bundles. Prefer using the
  /// static `const` properties on [MaterialSymbols] directly.
  static IconData byName(String name, {bool filled = false}) =>
      tryByName(name, filled: filled) ??
      (throw ArgumentError.value(
        name,
        'name',
        'Material Symbol "\$name" not found in MaterialSymbols. '
            'Choose a name from the generated MaterialSymbols catalog.',
      ));

  /// Looks up a Material Symbol by its canonical [name],
  /// or returns `null` if not found.
  ///
  /// When [filled] is `true`, returns the filled variant if available,
  /// falling back to the outlined variant.
  ///
  /// Only supported on the server/VM; throws [UnsupportedError] on the web so
  /// unused icons can be tree-shaken from client bundles. Prefer using the
  /// static `const` properties on [MaterialSymbols] directly.
  static IconData? tryByName(String name, {bool filled = false}) {
    if (kIsWeb) {
      throw UnsupportedError(
        'MaterialSymbols.byName and MaterialSymbols.tryByName are not '
        'supported on the web because they prevent tree-shaking unused icons. '
        'Use static properties on MaterialSymbols instead.',
      );
    }
    if (filled) {
      return _byName['\${name}_filled'] ?? _byName[name];
    }
    return _byName[name];
  }

  static const Map<String, IconData> _byName = {''');

    for (final entry in byNameEntries.entries) {
      buffer.writeln("    '${entry.key}': ${entry.value},");
    }

    buffer.writeln('  };');
    buffer.writeln('}');

    File(filePath).writeAsStringSync('${buffer.toString().trimRight()}\n');
  }

  static String _escapeDartString(String value) =>
      value.replaceAll('\\', '\\\\').replaceAll("'", "\\'");

  static String _toDartIdentifier(String name) {
    var sanitized = name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    if (sanitized.isEmpty || RegExp(r'^[0-9]').hasMatch(sanitized)) {
      sanitized = 'icon_$sanitized';
    }
    if (_dartKeywords.contains(sanitized)) {
      sanitized = '${sanitized}_';
    }
    return sanitized;
  }

  static const Set<String> _dartKeywords = {
    'abstract',
    'as',
    'assert',
    'async',
    'await',
    'base',
    'break',
    'case',
    'catch',
    'class',
    'const',
    'continue',
    'covariant',
    'default',
    'deferred',
    'do',
    'dynamic',
    'else',
    'enum',
    'export',
    'extends',
    'extension',
    'external',
    'factory',
    'false',
    'final',
    'finally',
    'for',
    'Function',
    'get',
    'hide',
    'if',
    'implements',
    'import',
    'in',
    'interface',
    'is',
    'late',
    'library',
    'mixin',
    'new',
    'null',
    'of',
    'on',
    'operator',
    'part',
    'required',
    'rethrow',
    'return',
    'sealed',
    'set',
    'show',
    'static',
    'super',
    'switch',
    'sync',
    'this',
    'throw',
    'true',
    'try',
    'typedef',
    'var',
    'void',
    'when',
    'while',
    'with',
    'yield',
  };
}

/// Extracts path data for the fixed view box used by the site's icon renderers.
///
/// Returns `null` for an incompatible or missing view box, or no path data.
String? materialSymbolPathFromSvg(String source) {
  final svg = XmlDocument.parse(source).rootElement;
  final viewBox = svg
      .getAttribute('viewBox')
      ?.trim()
      .split(RegExp(r'[\s,]+'))
      .map(double.tryParse)
      .toList(growable: false);
  if (viewBox case [0, -960, 960, 960]) {
    final paths = [
      for (final element in svg.findAllElements('path'))
        if (element.getAttribute('d')?.trim() case final d? when d.isNotEmpty)
          d.replaceAll(RegExp(r'\s+'), ' '),
    ];
    return paths.isEmpty ? null : paths.join(' ');
  }
  return null;
}
