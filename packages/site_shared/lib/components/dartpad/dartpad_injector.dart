// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:http/http.dart' as http;
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// The DartPad deployment that serves archive-backed embeds.
const _dartPadHost = 'dartpad.dev';

/// Replaces a server-rendered code example with an archive-backed DartPad.
@client
class DartPadInjector extends StatefulComponent {
  const DartPadInjector({
    required this.archive,
    required this.file,
    required this.source,
    required this.title,
    required this.height,
    this.theme,
    super.key,
  }) : assert(height > 0);

  final String archive;
  final String? file;
  final Component source;
  final String title;
  final String? theme;

  /// The height of the embedded DartPad in pixels.
  final int height;

  @override
  State<DartPadInjector> createState() => _DartPadInjectorState();
}

class _DartPadInjectorState extends State<DartPadInjector> {
  late final Uri _archiveUri = Uri.base.resolve(component.archive);

  // A hosted iframe can't fetch a loopback URL. When serving a static build
  // locally, read its archive from the parent page's origin instead.
  late final Future<String>? _localArchive = switch (_archiveUri.host) {
    'localhost' || '127.0.0.1' || '::1' =>
      http
          .readBytes(_archiveUri)
          .then(
            (bytes) => Uri.dataFromBytes(
              bytes,
              mimeType: 'application/gzip',
            ).toString(),
          ),
    _ => null,
  };

  @override
  Component build(BuildContext context) {
    if (!kIsWeb) return _frame();
    if (_localArchive case final local?) {
      return FutureBuilder<String>(
        future: local,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _frame(message: 'Could not load the local DartPad archive.');
          }
          if (snapshot.data case final archive?) return _embed(archive);
          return _frame();
        },
      );
    }
    return _embed(_archiveUri.toString());
  }

  Component _embed(String archive) {
    final url = Uri.https(_dartPadHost, '/', {
      'embed': 'true',
      'url': archive,
      'file': ?component.file,
      if (component.theme != 'auto') 'theme': component.theme ?? 'light',
    });
    // Keep local archive URLs under the 8 KiB request-target limit.
    if (archive.startsWith('data:') &&
        url.path.length + 1 + url.query.length >= 8192) {
      return _frame(
        message:
            'Open this page on a Firebase preview channel to run this example. '
            'Its project is too large for a local DartPad URL.',
      );
    }
    return _frame(url: url);
  }

  Component _frame({Uri? url, String? message}) {
    const classes = 'embedded-dartpad';
    final styles = Styles(height: component.height.px);
    return Component.fragment([
      if (message != null)
        p([.text(message)])
      else
        // Reserve space for the Run hint while the source is visible.
        p(
          classes: 'embedded-dartpad-hint',
          styles: url == null ? const Styles(visibility: .hidden) : null,
          const [
            .text('Select '),
            strong([.text('Run')]),
            .text(' to start the example.'),
          ],
        ),
      if (url == null)
        pre(classes: classes, styles: styles, [component.source])
      else
        iframe(
          const [],
          classes: classes,
          src: url.toString(),
          loading: MediaLoading.lazy,
          allow: 'clipboard-write',
          attributes: {'title': component.title},
          styles: styles,
        ),
    ]);
  }
}
