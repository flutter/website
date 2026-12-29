// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:test/test.dart';
import 'package:visual_diff/visual_diff.dart';

void main() {
  group('VisualDiffServer', () {
    late Directory diffDir;
    late Directory webDir;
    late VisualDiffServer server;
    late HttpClient client;

    setUp(() async {
      diffDir = Directory.systemTemp.createTempSync('vd-server-diff-');
      webDir = Directory.systemTemp.createTempSync('vd-server-web-');

      final manifestFile = File(path.join(diffDir.path, 'diff_manifest.json'));
      final manifest = DiffManifest.fromEntries(
        site: 'docs',
        baseRef: 'main',
        entries: const [],
      );
      manifest.saveToFile(manifestFile);

      File(path.join(webDir.path, 'index.html')).writeAsStringSync(
        '<!DOCTYPE html><html><body>Visual Diff App</body></html>',
      );
      File(path.join(webDir.path, 'app.js')).writeAsStringSync(
        'console.log("ready");',
      );

      server = await VisualDiffServer.start(
        visualDiffDirectory: diffDir,
        webAppDirectory: webDir,
      );
      client = HttpClient();
    });

    tearDown(() async {
      client.close();
      await server.close();
      if (diffDir.existsSync()) {
        diffDir.deleteSync(recursive: true);
      }
      if (webDir.existsSync()) {
        webDir.deleteSync(recursive: true);
      }
    });

    test('serves diff_manifest.json', () async {
      final req = await client.getUrl(
        Uri.parse('${server.url}/diff_manifest.json'),
      );
      final res = await req.close();
      expect(res.statusCode, equals(HttpStatus.ok));
      expect(res.headers.contentType?.mimeType, equals('application/json'));

      final body = await res.transform(utf8.decoder).join();
      final json = jsonDecode(body) as Map<String, dynamic>;
      expect(json['site'], equals('docs'));
    });

    test('serves web assets with proper content types', () async {
      final reqJs = await client.getUrl(Uri.parse('${server.url}/app.js'));
      final resJs = await reqJs.close();
      expect(resJs.statusCode, equals(HttpStatus.ok));
      expect(
        resJs.headers.contentType?.mimeType,
        equals('application/javascript'),
      );

      final reqHtml = await client.getUrl(Uri.parse('${server.url}/'));
      final resHtml = await reqHtml.close();
      expect(resHtml.statusCode, equals(HttpStatus.ok));
      expect(resHtml.headers.contentType?.mimeType, equals('text/html'));
    });

    test('returns 404 for nonexistent asset files', () async {
      final req = await client.getUrl(
        Uri.parse('${server.url}/missing.png'),
      );
      final res = await req.close();
      expect(res.statusCode, equals(HttpStatus.notFound));
    });

    test('rejects encoded paths outside the served directories', () async {
      final outsideDir = Directory.systemTemp.createTempSync('vd-outside-');
      addTearDown(() => outsideDir.deleteSync(recursive: true));
      File(
        path.join(outsideDir.path, 'secret.txt'),
      ).writeAsStringSync('secret');

      final target = '${path.basename(outsideDir.path)}%2fsecret.txt';
      for (final requestPath in [
        '/baseline/..%2f..%2f$target',
        '/..%2f$target',
      ]) {
        final req = await client.getUrl(Uri.parse('${server.url}$requestPath'));
        final res = await req.close();
        expect(res.statusCode, equals(HttpStatus.notFound));
        await res.drain<void>();
      }
    });

    test('does not let other origins read the report', () async {
      final req = await client.getUrl(
        Uri.parse('${server.url}/diff_manifest.json'),
      );
      final res = await req.close();
      expect(res.headers.value('Access-Control-Allow-Origin'), isNull);
      await res.drain<void>();
    });
  });
}
