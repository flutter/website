// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

@TestOn('browser')
library;

import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jaspr/client.dart';
import 'package:site_shared/components/dartpad/dartpad_injector.dart';
import 'package:test/test.dart';
import 'package:universal_web/web.dart' as web;

/// Tests the embed and its source fallback without running a DartPad project.
void main() {
  setUpAll(Jaspr.initializeApp);

  late web.Element root;
  setUp(() {
    // Keep the lazy iframe outside the viewport so it never needs to load.
    root = web.document.createElement('div')
      ..id = 'test-root'
      ..setAttribute('style', 'margin-top: 10000px');
    web.document.body!.appendChild(root);
    addTearDown(() => root.remove());
  });

  /// Mounts an embed whose project can change without replacing its state.
  ValueNotifier<String> mount(String archive) {
    final url = ValueNotifier(archive);
    addTearDown(url.dispose);
    final binding = runApp(
      ValueListenableBuilder(
        listenable: url,
        builder: (_, value) => DartPadInjector(
          archive: value,
          file: 'bin/main.dart',
          source: const Component.text('void main() {}'),
          title: 'Example',
          height: 400,
        ),
      ),
      attachTo: '#test-root',
    );
    addTearDown(binding.detachRootComponent);
    return url;
  }

  /// The DartPad URL assigned to the current iframe.
  Uri iframeUrl() =>
      Uri.parse(root.querySelector('iframe')!.getAttribute('src')!);

  test('updates the iframe and falls back to source for a long URL', () async {
    const first = 'https://example.org/assets/dartpad/PlH--KST5hg5.tar.gz';
    const second = 'https://example.org/assets/dartpad/xhK4jU_-wxyP.tar.gz';
    final archive = mount(first);
    await pumpEventQueue();

    expect(iframeUrl().host, 'dartpad.dev');
    expect(iframeUrl().queryParameters, {
      'embed': 'true',
      'url': first,
      'file': 'bin/main.dart',
      'theme': 'light',
    });
    archive.value = second;
    await pumpEventQueue();
    expect(iframeUrl().queryParameters['url'], second);

    archive.value = Uri.dataFromBytes(List.filled(7000, 0)).toString();
    await pumpEventQueue();
    expect(root.querySelector('iframe'), isNull);
    expect(root.querySelector('pre')!.textContent, 'void main() {}');
    expect(root.textContent, contains('too large'));
  });

  test('hides the previous local project during a new download', () async {
    final pending = Completer<http.Response>();
    await http.runWithClient(
      () async {
        final archive = mount('http://localhost/first.tar.gz');
        await pumpEventQueue();
        final url = iframeUrl().queryParameters['url']!;
        expect(Uri.parse(url).data!.contentAsBytes(), [1, 2, 3]);

        // Local previews can also use a LAN address.
        archive.value = 'http://192.168.1.20/second.tar.gz';
        await pumpEventQueue();
        expect(root.querySelector('iframe'), isNull);
        final source = root.querySelector('pre')!;
        expect(source.textContent, 'void main() {}');
        expect(source.getAttribute('tabindex'), '0');
        expect(source.getAttribute('aria-label'), 'Example');

        pending.complete(http.Response('Missing archive', 404));
        await pumpEventQueue();
        expect(root.textContent, contains('Could not load'));
        expect(root.querySelector('pre')!.textContent, 'void main() {}');
      },
      () => MockClient((request) async {
        if (request.url.path == '/first.tar.gz') {
          return http.Response.bytes([1, 2, 3], 200);
        }
        return await pending.future;
      }),
    );
  });
}
