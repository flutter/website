// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:dash_site_core/dash_site_core.dart';
import 'package:path/path.dart' as path;
import 'package:test/test.dart';

void main() {
  const docsSite = SiteConfig(
    name: 'docs',
    host: 'docs.flutter.dev',
    directory: 'sites/docs',
    buildOutputDirectory: 'sites/docs/build/jaspr',
    firebaseConfigPath: 'sites/docs/firebase.json',
    firebaseEmulatorPort: 5502,
    defaultFirebaseProjectId: 'flutter-docs-prod',
    jasprPort: 8081,
  );

  const wwwSite = SiteConfig(
    name: 'www',
    host: 'flutter.dev',
    directory: 'sites/www',
    buildOutputDirectory: 'sites/www/build/jaspr',
    firebaseConfigPath: 'sites/www/firebase.json',
    firebaseEmulatorPort: 5503,
    defaultFirebaseProjectId: 'flutter-dev-230821',
    jasprPort: 8082,
  );

  DashSiteConfig makeConfig({
    List<SiteConfig> sites = const [docsSite, wwwSite],
    String? defaultSiteName,
    String? Function(String)? invalidSiteError,
  }) => DashSiteConfig(
    description: 'Test CLI',
    sites: sites,
    defaultSiteName: defaultSiteName,
    rootSentinelPath: 'pubspec.yaml',
    formatDirectories: () => const [],
    testTargets: () => const [],
    checkAllTasks: (_) => const [],
    invalidSiteError: invalidSiteError,
  );

  group('DashSiteConfig', () {
    test('hasMultipleSites reflects site count', () {
      expect(makeConfig(sites: const [docsSite]).hasMultipleSites, isFalse);
      expect(makeConfig().hasMultipleSites, isTrue);
    });

    test('defaultSite resolves explicit default or first site', () {
      expect(makeConfig().defaultSite.name, 'docs');
      expect(makeConfig(defaultSiteName: 'www').defaultSite.name, 'www');
    });

    test('defaultSite throws StateError on empty sites or unknown default', () {
      expect(() => makeConfig(sites: const []).defaultSite, throwsStateError);
      expect(
        () => makeConfig(defaultSiteName: 'missing').defaultSite,
        throwsStateError,
      );
    });

    test('findSite returns matching SiteConfig or null', () {
      final config = makeConfig();
      expect(config.findSite('www'), same(wwwSite));
      expect(config.findSite('unknown'), isNull);
    });
  });

  group('DashSiteCommandRunner', () {
    test('registers --site only when multiple sites are configured', () {
      final singleRunner = DashSiteCommandRunner(
        makeConfig(sites: const [docsSite]),
      );
      expect(
        singleRunner.argParser.options.containsKey(siteOptionName),
        isFalse,
      );

      final multiRunner = DashSiteCommandRunner(makeConfig());
      expect(multiRunner.argParser.options.containsKey(siteOptionName), isTrue);
    });

    test('validates --site and supports custom invalidSiteError', () {
      final runner = DashSiteCommandRunner(
        makeConfig(
          invalidSiteError: (name) =>
              name == 'blog' ? 'Use --site=www instead.' : null,
        ),
      );

      expect(
        () => runner.parse(['--site=blog', 'build']),
        throwsA(
          isA<UsageException>().having(
            (e) => e.message,
            'message',
            'Use --site=www instead.',
          ),
        ),
      );

      expect(
        () => runner.parse(['--site=nope', 'build']),
        throwsA(isA<UsageException>()),
      );

      final parsed = runner.parse(['--site=www', 'build']);
      expect(parsed.option(siteOptionName), 'www');
    });

    test('registers extraCommands and resolves selectedSite', () async {
      late SiteConfig capturedSite;
      final runner = DashSiteCommandRunner(
        makeConfig(),
        extraCommands: [
          _ProbeCommand((site) {
            capturedSite = site;
          }),
        ],
      );

      final exitCode = await runner.run(['--site=www', 'probe']);
      expect(exitCode, 0);
      expect(capturedSite, same(wwwSite));
    });
  });

  group('utilities', () {
    test('nonEmpty ignores null, empty, and whitespace-only strings', () {
      expect(nonEmpty(null), isNull);
      expect(nonEmpty(''), isNull);
      expect(nonEmpty('   \t\n'), isNull);
      expect(nonEmpty('abc'), 'abc');
    });

    test('ArgResultExtensions.get and getOrThrow resolve values', () {
      final runner = DashSiteCommandRunner(
        makeConfig(),
        extraCommands: [_ArgProbeCommand()],
      );
      expect(
        runner.parse(['arg-probe', '--name=hi']).command.get('name', 'x'),
        'hi',
      );
      expect(runner.parse(['arg-probe']).command.get('name', 'x'), 'x');
      expect(
        runner
            .parse(['arg-probe', '--name=hi'])
            .command
            .getOrThrow<String>('name'),
        'hi',
      );
      expect(
        () => runner.parse(['arg-probe']).command.getOrThrow<String>('name'),
        throwsStateError,
      );
    });

    test(
      'findNestedDirectoriesWithPubspec handles missing and nested dirs',
      () {
        expect(
          findNestedDirectoriesWithPubspec(Directory('does_not_exist_12345')),
          isEmpty,
        );

        final tempDir = Directory.systemTemp.createTempSync('dash_site_test_');
        addTearDown(() => tempDir.deleteSync(recursive: true));

        final pkgA = Directory(path.join(tempDir.path, 'a'))..createSync();
        File(path.join(pkgA.path, 'pubspec.yaml')).writeAsStringSync('name: a');

        final nested = Directory(path.join(tempDir.path, 'group', 'b'))
          ..createSync(recursive: true);
        File(path.join(nested.path, 'pubspec.yaml'))
            .writeAsStringSync('name: b');

        final hidden = Directory(path.join(tempDir.path, '.hidden'))
          ..createSync();
        File(path.join(hidden.path, 'pubspec.yaml'))
            .writeAsStringSync('name: h');

        expect(
          findNestedDirectoriesWithPubspec(tempDir),
          [pkgA.path, nested.path]..sort(),
        );
      },
    );
  });

  group('verifyFirebaseConfigFile', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('firebase_cfg_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
    });

    File writeJson(String content) =>
        File(path.join(tempDir.path, 'firebase.json'))
          ..writeAsStringSync(content);

    test('fails on missing, malformed, or non-object JSON files', () {
      expect(
        verifyFirebaseConfigFile(
          File(path.join(tempDir.path, 'nope.json')),
          docsSite,
        ),
        1,
      );
      expect(
        writeJson('{invalid'),
        isA<File>().having(
          (f) => verifyFirebaseConfigFile(f, docsSite),
          'exitCode',
          1,
        ),
      );
      expect(verifyFirebaseConfigFile(writeJson('[]'), docsSite), 1);
      expect(
        verifyFirebaseConfigFile(writeJson('{"hosting": []}'), docsSite),
        1,
      );
    });

    test('validates emulator port when enabled', () {
      expect(
        verifyFirebaseConfig(
          {
            'hosting': <String, Object?>{'redirects': <Object?>[]},
            'emulators': <String, Object?>{
              'hosting': <String, Object?>{'port': 9999},
            },
          },
          docsSite,
          verifyEmulatorPort: true,
        ),
        1,
      );
      expect(
        verifyFirebaseConfig(
          {
            'hosting': <String, Object?>{'redirects': <Object?>[]},
          },
          docsSite,
          verifyEmulatorPort: false,
        ),
        0,
      );
    });

    test('validates redirect fields and duplicates', () {
      Map<String, Object?> withRedirects(List<Object?> redirects) => {
        'hosting': <String, Object?>{'redirects': redirects},
        'emulators': <String, Object?>{
          'hosting': <String, Object?>{'port': 5502},
        },
      };

      expect(
        verifyFirebaseConfig(
          withRedirects([
            {'source': '/a', 'destination': '/b'},
          ]),
          docsSite,
        ),
        0,
      );
      expect(
        verifyFirebaseConfig(
          withRedirects([
            {'source': '', 'destination': '/b'},
          ]),
          docsSite,
        ),
        1,
      );
      expect(
        verifyFirebaseConfig(
          withRedirects([
            {'source': '/a', 'destination': ''},
          ]),
          docsSite,
        ),
        1,
      );
      expect(
        verifyFirebaseConfig(
          withRedirects([
            {'source': '/a', 'destination': '/b'},
            {'source': '/a', 'destination': '/c'},
          ]),
          docsSite,
        ),
        1,
      );
    });
  });

  group('findInvalidLinkReferences', () {
    test('detects unrendered references while ignoring code and comments', () {
      const html = '''
        <!-- [ignored comment][ref] -->
        <pre><code>[ignored code][ref]</code></pre>
        <p><a href="https://github.com/flutter/flutter/pull/123">123</a> [engine][fix]</p>
        <li>[docs] Fix by @user in https://github.com/flutter/flutter/pull/456</li>
        <p>See [broken ref][target] and [short][].</p>
      ''';
      expect(findInvalidLinkReferencesInHtml(html), [
        '[broken ref][target]',
        '[short][]',
      ]);
    });

    test('scans HTML files recursively in a directory', () {
      final tempDir = Directory.systemTemp.createTempSync('link_refs_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final subDir = Directory(path.join(tempDir.path, 'sub'))..createSync();
      File(path.join(subDir.path, 'bad.html'))
          .writeAsStringSync('<p>Bad [link][missing]</p>');
      File(path.join(tempDir.path, 'good.html'))
          .writeAsStringSync('<p><a href="/ok">Good</a></p>');

      expect(findInvalidLinkReferences(tempDir), {
        path.join('sub', 'bad.html'): ['[link][missing]'],
      });
    });
  });

  group('formatDart', () {
    test('checks and formats Dart files in a target directory', () {
      final tempDir = Directory.systemTemp.createTempSync('format_dart_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final dartFile = File(path.join(tempDir.path, 'main.dart'))
        ..writeAsStringSync('void   main( ){print(1);}');

      final config = makeConfig();
      expect(
        formatDart(
          config,
          justCheck: true,
          workingDirectory: tempDir.path,
          directories: const ['.'],
        ),
        1,
      );
      expect(
        formatDart(
          config,
          justCheck: false,
          workingDirectory: tempDir.path,
          directories: const ['.'],
        ),
        0,
      );
      expect(
        formatDart(
          config,
          justCheck: true,
          workingDirectory: tempDir.path,
          directories: const ['.'],
        ),
        0,
      );
      expect(dartFile.readAsStringSync(), 'void main() {\n  print(1);\n}\n');
    });

    test('fails check when multiple files ending in 0 need formatting', () {
      final tempDir = Directory.systemTemp.createTempSync('format_dart_10_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      for (var i = 0; i < 10; i++) {
        File(path.join(tempDir.path, 'file_$i.dart'))
            .writeAsStringSync('void   main( ){print($i);}');
      }

      expect(
        formatDart(
          makeConfig(),
          justCheck: true,
          workingDirectory: tempDir.path,
          directories: const ['.'],
        ),
        1,
      );
    });
  });
}

final class _ProbeCommand extends Command<int> {
  _ProbeCommand(this.onRun);

  final void Function(SiteConfig site) onRun;

  @override
  String get description => 'Probe command for tests.';

  @override
  String get name => 'probe';

  @override
  Future<int> run() async {
    onRun(selectedSite);
    return 0;
  }
}

final class _ArgProbeCommand extends Command<int> {
  _ArgProbeCommand() {
    argParser.addOption('name');
  }

  @override
  String get description => 'Arg probe command.';

  @override
  String get name => 'arg-probe';

  @override
  Future<int> run() async => 0;
}
