// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:http/http.dart' as http;
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// Replaces a server-rendered code example with its DartPad project.
@client
final class DartPadInjector extends StatefulComponent {
  const DartPadInjector({
    required this.archive,
    required this.file,
    required this.source,
    required this.title,
    required this.height,
    this.theme,
    super.key,
  }) : assert(height > 0);

  /// The project archive's path in a static build or data URL in development.
  final String archive;

  /// The file to open if the entrypoint isn't `lib/main.dart`.
  final String? file;

  /// The code to display until DartPad can load the project.
  final Component source;
  final String title;
  final String? theme;

  /// The height of the embedded DartPad in pixels.
  final int height;

  @override
  State<DartPadInjector> createState() => _DartPadInjectorState();
}

final class _DartPadInjectorState extends State<DartPadInjector> {
  late final Uri _archiveUri = Uri.base.resolve(component.archive);

  // DartPad can't fetch a loopback URL.
  // Load a locally served static archive once and
  // pass it to DartPad as a data URL.
  late final Future<String>? _localArchive = switch (_archiveUri.host) {
    'localhost' || '127.0.0.1' || '::1' => _loadLocalArchive(),
    _ => null,
  };

  /// Returns the local archive as a data URL that DartPad can load.
  Future<String> _loadLocalArchive() async {
    final bytes = await http.readBytes(_archiveUri);
    return Uri.dataFromBytes(bytes, mimeType: 'application/gzip').toString();
  }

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
    final url = Uri.https('dartpad.dev', '/', {
      'embed': 'true',
      'url': archive,
      'file': ?component.file,
      if (component.theme != 'auto') 'theme': component.theme ?? 'light',
    });
    // The request target includes the path, the question mark, and the query.
    const maxRequestBytes = 8 * 1024;
    if (archive.startsWith('data:') &&
        url.path.length + 1 + url.query.length >= maxRequestBytes) {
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
