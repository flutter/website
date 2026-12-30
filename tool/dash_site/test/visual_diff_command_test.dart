// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:args/command_runner.dart';
import 'package:dash_site/dash_site.dart';
import 'package:dash_site/src/commands/visual_diff.dart';
import 'package:test/test.dart';

void main() {
  group('VisualDiffCommand', () {
    late CommandRunner<int> runner;
    late VisualDiffCommand command;

    setUp(() {
      runner = CommandRunner<int>('dash_site', 'CLI');
      command = VisualDiffCommand();
      runner.addCommand(command);
    });

    test('is named visual-diff', () {
      expect(command.name, equals('visual-diff'));
    });

    test('defines required flags and options', () {
      final parser = command.argParser;
      expect(parser.options.containsKey('update-baseline'), isTrue);
      expect(parser.options.containsKey('from'), isTrue);
      expect(parser.options.containsKey('branch'), isTrue);
      expect(parser.options.containsKey('current'), isTrue);
      expect(parser.options.containsKey('build'), isTrue);
      expect(parser.options.containsKey('open'), isTrue);
      expect(parser.options.containsKey('serve'), isTrue);
      expect(parser.options.containsKey('route'), isTrue);
      expect(parser.options.containsKey('route-filter'), isTrue);
      expect(parser.options.containsKey('limit'), isTrue);
      expect(parser.options.containsKey('viewport'), isTrue);
      expect(parser.options.containsKey('concurrency'), isTrue);
      expect(parser.options.containsKey('renderer-path'), isTrue);
      expect(parser.options.containsKey('output-dir'), isTrue);
      expect(parser.options.containsKey('max-height'), isTrue);
      expect(parser.options.containsKey('javascript'), isTrue);
      expect(parser.options.containsKey('min-diff-pixels'), isTrue);
      expect(parser.options.containsKey('retry-failed'), isTrue);
    });

    for (final (option, alternative) in [
      ('from', '--current --no-build'),
      ('branch', '--no-build without --branch'),
    ]) {
      test('rejects --no-build with --$option', () async {
        await expectLater(
          DashSiteCommandRunner().run([
            'visual-diff',
            '--$option=main',
            '--no-build',
          ]),
          throwsA(
            isA<UsageException>().having(
              (e) => e.message,
              'message',
              allOf(contains('--$option'), contains(alternative)),
            ),
          ),
        );
      });
    }
  });
}
