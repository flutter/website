// Copyright 2025 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

import '../../../material_symbols.dart';
import '../button.dart';
import '../dropdown.dart';

/// A dropdown menu of actions for the current page.
///
/// The menu offers native sharing when available and link copying otherwise.
@client
final class PageHeaderOptions extends StatefulComponent {
  /// Creates a menu for the page with the given [title].
  ///
  /// A `null` URL hides the corresponding actions.
  const PageHeaderOptions({
    required this.title,
    this.markdownUrl,
    this.sourceUrl,
    this.issueUrl,
    super.key,
  });

  /// The title to include when sharing the page.
  final String title;

  /// The URL for copying or viewing the page as Markdown.
  final String? markdownUrl;

  /// The URL of the page's source file on GitHub.
  final String? sourceUrl;

  /// The URL for reporting an issue with this page.
  final String? issueUrl;

  @override
  State<PageHeaderOptions> createState() => _PageHeaderOptionsState();
}

/// The sharing options and clipboard feedback for [PageHeaderOptions].
final class _PageHeaderOptionsState extends State<PageHeaderOptions> {
  /// The HTML ID that the dropdown uses to track clicks and focus.
  static const String _optionsId = 'page-header-options';

  /// The ID of the live region that describes the Markdown copy button.
  static const String _copyStatusId = '$_optionsId-copy-status';

  /// Whether the browser can share this page through its native share UI.
  bool _isShareSupported = false;

  /// The feedback and reset timer for the link copy button.
  final _linkCopy = _CopyAction();

  /// The feedback and reset timer for the Markdown copy button.
  final _markdownCopy = _CopyAction();

  @override
  void initState() {
    super.initState();
    _checkShareSupport();
  }

  /// Checks whether the browser can share [_shareData].
  ///
  /// Falls back to link copying if the Web Share API is unavailable.
  void _checkShareSupport() {
    if (kIsWeb) {
      try {
        _isShareSupported = web.window.navigator.canShare(_shareData);
      } catch (_) {
        _isShareSupported = false;
      }
      setState(() {});
    }
  }

  /// The current page URL without the query string or fragment.
  String get _currentBaseUrl =>
      web.window.location.origin + web.window.location.pathname;

  /// The URL and title to pass to the browser's share dialog.
  web.ShareData get _shareData => web.ShareData(
    url: _currentBaseUrl,
    title: component.title,
  );

  /// Runs [write] and displays the result for two seconds.
  ///
  /// Ignores repeat clicks while [action] is busy.
  Future<void> _copy(_CopyAction action, Future<void> Function() write) async {
    if (!kIsWeb || action.isBusy) return;

    action.resetTimer?.cancel();
    setState(() => action.state = _CopyState.copying);

    var result = _CopyState.copied;
    try {
      await write();
    } on Object {
      result = _CopyState.failed;
    }

    if (!mounted) return;
    setState(() => action.state = result);
    action.resetTimer = Timer(const Duration(seconds: 2), () {
      setState(() => action.state = _CopyState.idle);
    });
  }

  /// Copies [_currentBaseUrl] to the clipboard as plain text.
  Future<void> _copyLink() => _copy(
    _linkCopy,
    () => web.window.navigator.clipboard.writeText(_currentBaseUrl).toDart,
  );

  /// Copies the Markdown from [markdownUrl] to the clipboard as plain text.
  Future<void> _copyMarkdown(String markdownUrl) => _copy(_markdownCopy, () {
    // Hand the clipboard the still-pending Markdown so the write starts
    // synchronously during the click and keeps user activation.
    final markdown = {
      'text/plain': _loadMarkdown(markdownUrl).then((md) => md.toJS).toJS,
    }.jsify();
    return web.window.navigator.clipboard
        .write([web.ClipboardItem(markdown! as JSObject)].toJS)
        .toDart;
  });

  /// Loads the Markdown at [markdownUrl] and decodes it as UTF-8.
  ///
  /// Throws a [StateError] if the HTTP status code is outside the 2xx range.
  Future<String> _loadMarkdown(String markdownUrl) async {
    final response = await http.get(Uri.parse(markdownUrl));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Unable to load Markdown from $markdownUrl (${response.statusCode}).',
      );
    }

    return utf8.decode(response.bodyBytes);
  }

  @override
  void dispose() {
    _linkCopy.resetTimer?.cancel();
    _markdownCopy.resetTimer?.cancel();
    super.dispose();
  }

  @override
  Component build(BuildContext _) => Dropdown(
    id: _optionsId,
    toggle: const Button(
      icon: MaterialSymbols.more_vert,
      title: 'View page options.',
    ),
    content: nav(
      classes: 'dropdown-menu',
      attributes: const {
        'role': 'menu',
      },
      [
        ul(
          [
            li(
              [
                if (_isShareSupported)
                  Button(
                    icon: MaterialSymbols.share,
                    content: 'Share page',
                    onClick: () {
                      web.window.navigator.share(_shareData).toDart.ignore();
                    },
                  )
                else
                  Button(
                    icon: _linkCopy.state.icon ?? MaterialSymbols.link,
                    content: _linkCopy.state.linkLabel,
                    attributes: {
                      'aria-live': 'polite',
                      'aria-atomic': 'true',
                      ..._linkCopy.busyAttributes,
                    },
                    onClick: _copyLink,
                  ),
              ],
            ),
            if (component.markdownUrl case final markdownUrl?) ...[
              li(
                [
                  Button(
                    icon:
                        _markdownCopy.state.icon ??
                        MaterialSymbols.content_copy,
                    content: 'Copy as Markdown',
                    title: 'Copy this page as Markdown to your clipboard.',
                    attributes: {
                      'aria-describedby': _copyStatusId,
                      ..._markdownCopy.busyAttributes,
                    },
                    onClick: () => _copyMarkdown(markdownUrl),
                  ),
                  span(
                    id: _copyStatusId,
                    classes: 'copy-markdown-status',
                    attributes: const {
                      'role': 'status',
                      'aria-live': 'polite',
                      'aria-atomic': 'true',
                    },
                    [.text(_markdownCopy.state.markdownAnnouncement)],
                  ),
                ],
              ),
              li(
                [
                  Button(
                    icon: MaterialSymbols.markdown,
                    content: 'View as Markdown',
                    href: markdownUrl,
                    attributes: const {
                      'target': '_blank',
                      'rel': 'noopener',
                    },
                  ),
                ],
              ),
              if (component.issueUrl != null) const DropdownDivider(),
            ],
            if (component.sourceUrl case final sourceUrl?)
              li(
                [
                  Button(
                    icon: MaterialSymbols.docs,
                    content: 'Open on GitHub',
                    href: sourceUrl,
                    attributes: const {
                      'target': '_blank',
                      'rel': 'noopener',
                    },
                  ),
                ],
              ),
            if (component.issueUrl case final issueUrl?)
              li(
                [
                  Button(
                    icon: MaterialSymbols.bug_report,
                    content: 'Report an issue',
                    href: issueUrl,
                    attributes: const {
                      'target': '_blank',
                      'rel': 'noopener',
                    },
                  ),
                ],
              ),
          ],
        ),
      ],
    ),
  );
}

/// The state and reset timer for a single copy button.
final class _CopyAction {
  /// The feedback to display for the latest copy attempt.
  _CopyState state = _CopyState.idle;

  /// The timer that restores the button to [_CopyState.idle].
  Timer? resetTimer;

  /// Whether the clipboard write is still pending.
  bool get isBusy => state == _CopyState.copying;

  /// The ARIA attributes that mark a busy button as unavailable.
  ///
  /// A native `disabled` attribute would drop focus and close the dropdown.
  Map<String, String> get busyAttributes =>
      isBusy ? const {'aria-busy': 'true', 'aria-disabled': 'true'} : const {};
}

/// The icon and text for each stage of a clipboard write.
enum _CopyState {
  /// The button shows its default icon and label.
  idle(null, 'Copy link', ''),

  /// The content is being loaded or written to the clipboard.
  copying(
    MaterialSymbols.progress_activity,
    'Copying link…',
    'Copying Markdown.',
  ),

  /// The browser confirmed that the clipboard write succeeded.
  copied(MaterialSymbols.check, 'Link copied!', 'Markdown copied.'),

  /// Loading the content or writing it to the clipboard failed.
  failed(
    MaterialSymbols.error,
    "Couldn't copy link",
    "Couldn't copy Markdown.",
  );

  /// Pairs a shared status icon with feedback for each copy action.
  const _CopyState(this.icon, this.linkLabel, this.markdownAnnouncement);

  /// The status icon, or `null` to use the button's default icon.
  final IconData? icon;

  /// The visible label for the link copy button.
  final String linkLabel;

  /// The text to announce while the Markdown button's label stays fixed.
  final String markdownAnnouncement;
}
