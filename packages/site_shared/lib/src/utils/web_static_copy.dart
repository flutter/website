// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

import '../../components/common/static_copy_button.dart';
import 'web_code_block_copy.dart';

bool _staticCopyDelegationInitialized = false;

/// Registers a single delegated document click listener for all buttons marked
/// with [staticCopyAttribute].
void setUpStaticCopyButtons() {
  if (_staticCopyDelegationInitialized) {
    return;
  }
  _staticCopyDelegationInitialized = true;

  web.document.addEventListener(
    'click',
    ((web.Event event) {
      final target = event.target;
      if (!target.isA<web.Element>()) {
        return;
      }

      final button = (target as web.Element).closest(
        'button[$staticCopyAttribute]',
      );
      if (button == null) {
        return;
      }

      final toCopy = button.getAttribute(staticCopyAttribute);
      if (toCopy == null || toCopy.isEmpty) {
        return;
      }

      unawaited(copyToClipboardWithFeedback(button, toCopy));
    }).toJS,
  );
}
