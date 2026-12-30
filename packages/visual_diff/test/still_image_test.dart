// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:test/test.dart';
import 'package:visual_diff/src/server/still_image.dart';

void main() {
  group('keepFirstFrame', () {
    test('removes later frames from an animated GIF', () {
      final first = img.Image(width: 4, height: 4, frameDuration: 100)
        ..clear(img.ColorRgb8(255, 0, 0));
      final second = img.Image(width: 4, height: 4, frameDuration: 100)
        ..clear(img.ColorRgb8(0, 0, 255));
      final bytes = img.encodeGif(first..addFrame(second));
      expect(img.decodeGif(bytes)!.numFrames, 2);

      final decoded = img.decodeGif(keepFirstFrame(bytes))!;
      expect(decoded.numFrames, 1);
      final pixel = decoded.convert(numChannels: 3).getPixel(1, 1);
      expect(pixel.r, greaterThan(pixel.b));
    });

    test('stops the animation of an animated PNG', () {
      final first = img.Image(width: 4, height: 4)
        ..clear(img.ColorRgb8(255, 0, 0));
      final second = img.Image(width: 4, height: 4)
        ..clear(img.ColorRgb8(0, 0, 255));
      final bytes = img.encodePng(first..addFrame(second));
      expect(img.decodePng(bytes)!.numFrames, 2);

      final decoded = img.decodePng(keepFirstFrame(bytes))!;
      expect(decoded.numFrames, 1);
      expect(decoded.getPixel(1, 1).r, 255);
    });

    test('removes later frames from an animated WebP image', () {
      final frame = [...'ANMF'.codeUnits, 3, 0, 0, 0, 1, 2, 3, 0];
      // The first chunk has an odd length to check that padding is skipped.
      final start = [
        ...'WEBP'.codeUnits,
        ...[...'ICCP'.codeUnits, 1, 0, 0, 0, 7, 0],
        ...frame,
      ];
      final bytes = Uint8List.fromList([
        ...[...'RIFF'.codeUnits, start.length + frame.length, 0, 0, 0],
        ...start,
        ...frame,
      ]);

      expect(keepFirstFrame(bytes), [
        ...[...'RIFF'.codeUnits, start.length, 0, 0, 0],
        ...start,
      ]);
    });

    test('leaves other files unchanged', () {
      final png = img.encodePng(img.Image(width: 4, height: 4));
      final gif = img.encodeGif(img.Image(width: 4, height: 4));
      for (final bytes in [png, Uint8List(0), png.sublist(0, 5)]) {
        expect(keepFirstFrame(bytes), same(bytes));
      }
      // Truncated images don't have a complete first frame.
      final truncated = gif.sublist(0, gif.length - 4);
      expect(keepFirstFrame(truncated), same(truncated));
    });
  });
}
