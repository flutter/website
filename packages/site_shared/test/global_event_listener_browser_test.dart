// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

@TestOn('browser')
library;

import 'package:jaspr/client.dart';
import 'package:site_shared/components/utils/global_event_listener.dart';
import 'package:test/test.dart';
import 'package:universal_web/web.dart' as web;

void main() {
  test('updates document listeners when callbacks change', () async {
    final calls = <String>[];
    const child = Component.empty();
    final listener = ValueNotifier(
      GlobalEventListener(
        child,
        onClick: (_) => calls.add('original click'),
        onScroll: (_) => calls.add('scroll'),
      ),
    );
    addTearDown(listener.dispose);
    final binding = runApp(
      ValueListenableBuilder(
        listenable: listener,
        builder: (_, value) => value,
      ),
    );
    addTearDown(binding.detachRootComponent);

    void dispatchEvents() {
      calls.clear();
      web.document
        ..dispatchEvent(web.MouseEvent('click'))
        ..dispatchEvent(
          web.KeyboardEvent('keydown', web.KeyboardEventInit(key: 'Escape')),
        )
        ..dispatchEvent(web.Event('scroll'));
    }

    dispatchEvents();
    expect(calls, ['original click', 'scroll']);

    final withKeyboard = GlobalEventListener(
      child,
      onClick: (_) => calls.add('new click'),
      onKeyDown: (event) => calls.add(event.key),
    );

    Future<void> update(GlobalEventListener next) async {
      listener.value = next;
      await pumpEventQueue();
    }

    // Changes the click callback, adds keydown, and removes scroll.
    await update(withKeyboard);
    dispatchEvents();
    expect(calls, ['new click', 'Escape']);

    await update(const GlobalEventListener(child));
    dispatchEvents();
    expect(calls, isEmpty);

    // Subscribes again after the earlier subscriptions were cancelled.
    await update(withKeyboard);
    dispatchEvents();
    expect(calls, ['new click', 'Escape']);

    // Cancels all subscriptions when the listener is disposed.
    binding.detachRootComponent();
    dispatchEvents();
    expect(calls, isEmpty);
  });
}
