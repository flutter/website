// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:js_interop';

import 'package:universal_web/web.dart' as web;

/// Whether [event] should go to a focused field or the browser
/// instead of triggering a keyboard shortcut.
bool isReservedKeyEvent(web.KeyboardEvent event) =>
    event.ctrlKey ||
    event.metaKey ||
    event.altKey ||
    isTextFieldFocused ||
    (_isSliderFocused && event.key.startsWith('Arrow'));

/// Whether a field that accepts typed text has focus.
///
/// Sliders are also input elements, but they don't accept text.
bool get isTextFieldFocused {
  final element = web.document.activeElement;
  if (element == null) return false;
  if (element.isA<web.HTMLTextAreaElement>()) return true;
  return element.isA<web.HTMLInputElement>() && !_isSliderFocused;
}

bool get _isSliderFocused {
  final element = web.document.activeElement;
  return element != null &&
      element.isA<web.HTMLInputElement>() &&
      (element as web.HTMLInputElement).type == 'range';
}
