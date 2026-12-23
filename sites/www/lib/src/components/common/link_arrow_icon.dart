// Copyright 2026, the Flutter authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that
// can be found in the LICENSE file.

import 'package:jaspr/jaspr.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/material_symbols.dart';

class LinkArrowIcon extends StatelessComponent {
  const LinkArrowIcon({this.large = false, super.key});

  final bool large;

  @override
  Component build(BuildContext context) {
    return Icon(
      MaterialSymbols.arrow_forward,
      classes: ['link-arrow-icon', if (large) 'link-arrow-icon-large'],
    );
  }
}
