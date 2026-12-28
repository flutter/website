// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

/// A component that listens for events on the browser document.
///
/// Callbacks receive events that reach [web.document],
/// including those that originate outside [child].
/// For example, a menu can use [onClick] to detect clicks outside the menu.
///
/// On the server, this component only renders [child].
final class GlobalEventListener extends StatefulComponent {
  /// Creates a listener that renders [child] and handles the specified events.
  ///
  /// Each callback is optional.
  /// To stop listening for an event,
  /// pass `null` for its callback on the next build.
  const GlobalEventListener(
    this.child, {
    this.onClick,
    this.onKeyDown,
    this.onScroll,
    super.key,
  });

  /// The subtree to render while listening for events.
  final Component child;

  /// The callback for `click` events that reach the document.
  final void Function(web.MouseEvent)? onClick;

  /// The callback for `keydown` events that reach the document.
  final void Function(web.KeyboardEvent)? onKeyDown;

  /// The callback for `scroll` events on the document.
  final void Function(web.Event)? onScroll;

  /// Creates the state that manages this listener's document subscriptions.
  @override
  State<GlobalEventListener> createState() => _GlobalEventListenerState();
}

/// The subscription state for a mounted [GlobalEventListener].
class _GlobalEventListenerState extends State<GlobalEventListener> {
  /// The active subscription for [GlobalEventListener.onClick], if any.
  StreamSubscription<web.MouseEvent>? _clickSubscription;

  /// The active subscription for [GlobalEventListener.onKeyDown], if any.
  StreamSubscription<web.KeyboardEvent>? _keyDownSubscription;

  /// The active subscription for [GlobalEventListener.onScroll], if any.
  StreamSubscription<web.Event>? _scrollSubscription;

  @override
  void initState() {
    super.initState();
    _updateListeners();
  }

  @override
  void didUpdateComponent(GlobalEventListener oldComponent) {
    super.didUpdateComponent(oldComponent);
    _updateListeners();
  }

  /// Keeps one document subscription per non-null callback in the browser.
  void _updateListeners() {
    if (!kIsWeb) return;

    _clickSubscription = _updateSubscription(
      _clickSubscription,
      web.EventStreamProviders.clickEvent,
      (listener) => listener.onClick,
    );
    _keyDownSubscription = _updateSubscription(
      _keyDownSubscription,
      web.EventStreamProviders.keyDownEvent,
      (listener) => listener.onKeyDown,
    );
    _scrollSubscription = _updateSubscription(
      _scrollSubscription,
      web.EventStreamProviders.scrollEvent,
      (listener) => listener.onScroll,
    );
  }

  /// Returns a document subscription to [provider]'s events
  /// if [callbackOf] returns a callback for the current component,
  /// reusing [subscription] if it exists.
  ///
  /// Otherwise, cancels [subscription] and returns `null`.
  ///
  /// The subscription calls the current component's callback for each event,
  /// so a callback can change between builds without resubscribing.
  StreamSubscription<T>? _updateSubscription<T extends web.Event>(
    StreamSubscription<T>? subscription,
    web.EventStreamProvider<T> provider,
    void Function(T)? Function(GlobalEventListener) callbackOf,
  ) {
    if (callbackOf(component) == null) {
      // Canceling removes the document listener synchronously,
      // so its returned future has nothing to wait for.
      unawaited(subscription?.cancel());
      return null;
    }

    return subscription ??
        provider
            .forTarget(web.document)
            .listen((event) => callbackOf(component)?.call(event));
  }

  @override
  void dispose() {
    // Each cancel removes its document listener synchronously,
    // so there's nothing to wait for before disposing.
    unawaited(_clickSubscription?.cancel());
    unawaited(_keyDownSubscription?.cancel());
    unawaited(_scrollSubscription?.cancel());
    super.dispose();
  }

  @override
  Component build(BuildContext _) => component.child;
}
