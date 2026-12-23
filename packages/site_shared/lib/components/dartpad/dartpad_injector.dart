// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:http/http.dart' as http;
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// A server-rendered code example that opens in DartPad after hydration.
///
/// Readers can still access the source with JavaScript disabled or
/// if the browser can't prepare a locally hosted project for DartPad.
@client
final class DartPadInjector extends StatefulComponent {
  /// Creates an embed for [archive] with [source] as its fallback.
  const DartPadInjector({
    required this.archive,
    required this.file,
    required this.source,
    required this.title,
    required this.height,
    this.theme,
    super.key,
  }) : assert(height > 0),
       assert(
         theme == null ||
             theme == 'light' ||
             theme == 'dark' ||
             theme == 'auto',
         'DartPad themes must be "light", "dark", or "auto".',
       );

  /// The project archive's path in a static build or data URL in development.
  final String archive;

  /// The file to open if the entrypoint isn't `lib/main.dart`.
  final String? file;

  /// The server-rendered `code` element shown before the iframe is ready.
  final Component source;

  /// The accessible name of the example and its iframe.
  final String title;

  /// The initial DartPad theme, either `light` (default), `dark`, or `auto`.
  ///
  /// With `auto`, DartPad chooses the theme.
  final String? theme;

  /// The height of the embedded DartPad in pixels.
  final int height;

  @override
  State<DartPadInjector> createState() => _DartPadInjectorState();
}

/// Resolves the current archive and reuses its local download across builds.
final class _DartPadInjectorState extends State<DartPadInjector> {
  /// The absolute URL of the project on the current page.
  late Uri _archiveUri;

  /// The pending or completed data URL for a local archive, if needed.
  Future<Uri>? _localArchive;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) _resolveArchive();
  }

  @override
  void didUpdateComponent(DartPadInjector oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (kIsWeb && oldComponent.archive != component.archive) {
      _resolveArchive();
    }
  }

  /// Resolves the archive against the page URL and starts any local download.
  ///
  /// DartPad can load a public URL or a data URL directly, but it can't
  /// fetch an archive from a local preview of the static site.
  /// Previews can use any host, such as a LAN address, but only they use HTTP.
  void _resolveArchive() {
    _archiveUri = Uri.base.resolve(component.archive);
    final isLocal =
        _archiveUri.isScheme('http') ||
        const {'localhost', '127.0.0.1', '::1'}.contains(_archiveUri.host);
    _localArchive = isLocal ? _loadLocalArchive(_archiveUri) : null;
  }

  /// Downloads the archive at [uri] and encodes it as a data URL.
  Future<Uri> _loadLocalArchive(Uri uri) async {
    final bytes = await http.readBytes(uri);
    return Uri.dataFromBytes(bytes, mimeType: 'application/gzip');
  }

  @override
  Component build(BuildContext context) {
    if (!kIsWeb) return _frame();
    if (_localArchive case final local?) {
      return FutureBuilder<Uri>(
        future: local,
        builder: (_, snapshot) {
          // A pending snapshot can still contain the previous project's data.
          if (snapshot.connectionState != .done) return _frame();
          if (snapshot.hasError) {
            return _frame(message: 'Could not load the local DartPad archive.');
          }
          return _embed(snapshot.requireData);
        },
      );
    }
    return _embed(_archiveUri);
  }

  /// Embeds [archive] or shows the source if the request would be too large.
  Component _embed(Uri archive) {
    final url = Uri.https('dartpad.dev', '/', {
      'embed': 'true',
      'url': archive.toString(),
      'file': ?component.file,
      if (component.theme != 'auto') 'theme': component.theme ?? 'light',
    });
    // The request target includes the path, the question mark, and the query.
    const maxRequestBytes = 8 * 1024;
    if (archive.isScheme('data') &&
        url.path.length + 1 + url.query.length >= maxRequestBytes) {
      return _frame(
        message:
            'Open this page on a Firebase preview channel to run this example. '
            'Its project is too large for a local DartPad URL.',
      );
    }
    return _frame(url: url);
  }

  /// Renders the iframe at [url] or the source with an optional [message].
  ///
  /// Both states reserve the same space for the example and the Run hint.
  Component _frame({Uri? url, String? message}) {
    const classes = 'embedded-dartpad';
    final styles = Styles(height: component.height.px);
    return Component.fragment([
      p(
        message != null
            ? [.text(message)]
            : const [
                .text('Select '),
                strong([.text('Run')]),
                .text(' to start the example.'),
              ],
        classes: 'embedded-dartpad-hint',
        styles: url == null && message == null
            ? const Styles(visibility: .hidden)
            : null,
      ),
      if (url == null)
        pre(
          [component.source],
          classes: classes,
          styles: styles,
          attributes: {'tabindex': '0', 'aria-label': component.title},
        )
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
