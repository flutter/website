// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop_unsafe';

import 'package:jaspr/client.dart';
import 'package:site_shared/components/common/client/page_header_options.dart';
import 'package:site_shared/material_symbols.dart';
import 'package:test/test.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

void main() {
  setUpAll(Jaspr.initializeApp);

  final navigator = web.window.navigator;
  tearDown(() {
    navigator.delete('canShare'.toJS);
    navigator.clipboard.delete('writeText'.toJS);
    navigator.clipboard.delete('write'.toJS);
  });

  Future<web.HTMLButtonElement> openMenu({bool canShare = false}) async {
    navigator['canShare'] = (() => canShare).toJS;
    final root = web.document.createElement('div')..id = 'test-root';
    web.document.body!.appendChild(root);
    final binding = runApp(
      const PageHeaderOptions(
        title: 'Example',
        markdownUrl: 'data:text/plain,Example',
      ),
      attachTo: '#test-root',
    );
    addTearDown(() {
      binding.detachRootComponent();
      root.remove();
    });
    await pumpEventQueue();
    (root.querySelector('.dropdown-button')! as web.HTMLButtonElement).click();
    await pumpEventQueue();
    return root.querySelector('.dropdown-menu button')!
        as web.HTMLButtonElement;
  }

  void expectIcon(web.Element button, IconData icon) {
    expect(button.querySelector('path')!.getAttribute('d'), icon.path);
  }

  test(
    'confirms a link copy only after the clipboard write succeeds',
    () async {
      final write = Completer<void>();
      final urls = <String>[];
      navigator.clipboard['writeText'] = ((String url) {
        urls.add(url);
        return write.future.toJS;
      }).toJS;

      final button = await openMenu();
      expect(button.textContent, 'Copy link');
      expect(button.getAttribute('aria-live'), 'polite');
      button
        ..focus()
        ..click()
        ..click();
      await pumpEventQueue();

      final location = web.window.location;
      expect(urls, [location.origin + location.pathname]);
      expect(button.getAttribute('aria-busy'), 'true');
      expect(button.getAttribute('aria-disabled'), 'true');
      expect(button.textContent, 'Copying link…');

      write.complete();
      await pumpEventQueue();
      expect(button.textContent, 'Link copied!');
      expectIcon(button, MaterialSymbols.check);
      expect(button.hasAttribute('aria-busy'), isFalse);
      expect(button.hasAttribute('aria-disabled'), isFalse);
      expect(web.document.activeElement, button);

      await Future.pause(const Duration(milliseconds: 2100));
      expect(button.textContent, 'Copy link');
      expectIcon(button, MaterialSymbols.link);
    },
  );

  test('reports a rejected clipboard write and allows a retry', () async {
    navigator.clipboard['writeText'] = (() {
      return Future<void>.error(StateError('Denied')).toJS;
    }).toJS;
    final button = await openMenu();
    button.click();
    await pumpEventQueue();
    expect(button.textContent, "Couldn't copy link");
    expectIcon(button, MaterialSymbols.error);

    navigator.clipboard['writeText'] = (() => Future<void>.value().toJS).toJS;
    button.click();
    await pumpEventQueue();
    expect(button.textContent, 'Link copied!');
  });

  test('keeps link and Markdown copy feedback independent', () async {
    final write = Completer<void>();
    web.ClipboardItem? item;
    navigator.clipboard['write'] = ((web.ClipboardItems items) {
      item = items.toDart.single;
      return write.future.toJS;
    }).toJS;
    navigator.clipboard['writeText'] = (() => Future<void>.value().toJS).toJS;

    final link = await openMenu();
    final status = web.document.querySelector('.copy-markdown-status')!;
    final markdown = status.previousElementSibling! as web.HTMLButtonElement;
    markdown.click();
    // The clipboard write must start during the click, before Markdown loads.
    expect(item, isNotNull);
    link.click();
    await pumpEventQueue();
    expect(link.textContent, 'Link copied!');
    expect(markdown.getAttribute('aria-busy'), 'true');
    expect(status.textContent, 'Copying Markdown.');

    final blob = await item!.getType('text/plain').toDart;
    expect((await blob.text().toDart).toDart, 'Example');
    write.complete();
    await pumpEventQueue();
    expect(markdown.textContent, 'Copy as Markdown');
    expect(markdown.hasAttribute('aria-busy'), isFalse);
    expect(status.textContent, 'Markdown copied.');
  });

  test('offers native sharing when supported', () async {
    final button = await openMenu(canShare: true);
    expect(button.textContent, 'Share page');
  });
}
