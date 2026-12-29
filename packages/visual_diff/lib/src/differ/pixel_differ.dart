// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:math' as math;

import 'package:image/image.dart' as img;
import 'package:meta/meta.dart';

import '../models/diff_entry.dart';

/// The result of a pixel-by-pixel comparison between two images.
@immutable
final class PixelDiffResult {
  /// The total number of differing pixels detected.
  final int diffPixels;

  /// The total number of pixels evaluated (`max(width) * max(height)`).
  final int totalPixels;

  /// The percentage of differing pixels (0.0 to 100.0).
  final double diffPercentage;

  /// The mask that highlights changed pixels, if the images differ.
  final img.Image? diffImage;

  /// The smallest rectangle that contains all changed pixels, if any.
  final DiffBoundingBox? boundingBox;

  const PixelDiffResult({
    required this.diffPixels,
    required this.totalPixels,
    required this.diffPercentage,
    this.diffImage,
    this.boundingBox,
  });

  bool get hasDiff => diffPixels > 0;
}

/// A pixel comparator that highlights differences between two images.
///
/// The comparison uses the distance between RGBA values.
/// Pixels outside either image's bounds count as differences.
final class PixelDiffer {
  /// The largest normalized color distance that counts as a match (0 to 1).
  final double threshold;

  /// The minimum number of differing pixels for an image to count as changed.
  final int minDiffPixels;

  /// The red component of the highlight color.
  final int highlightR;

  /// The green component of the highlight color.
  final int highlightG;

  /// The blue component of the highlight color.
  final int highlightB;

  /// The alpha component of the highlight color.
  final int highlightA;

  const PixelDiffer({
    this.threshold = 0.08,
    this.minDiffPixels = 50,
    this.highlightR = 255,
    this.highlightG = 0,
    this.highlightB = 122,
    this.highlightA = 255,
  });

  /// Compares [baseline] with [current] and highlights changed pixels.
  PixelDiffResult compare(img.Image baseline, img.Image current) {
    final width = math.max(baseline.width, current.width);
    final height = math.max(baseline.height, current.height);
    final totalPixels = width * height;

    if (totalPixels == 0) {
      return const PixelDiffResult(
        diffPixels: 0,
        totalPixels: 0,
        diffPercentage: 0.0,
      );
    }

    var diffPixels = 0;
    var minX = width;
    var minY = height;
    var maxX = -1;
    var maxY = -1;

    // Compare squared distances to avoid a square root for each pixel.
    // Each of the four RGBA channels can differ by up to 255.
    const maxDistanceSquared = 4.0 * 255.0 * 255.0;
    final thresholdDistanceSquared = threshold * threshold * maxDistanceSquared;

    // Count differences before allocating memory for the mask.
    for (var y = 0; y < height; y++) {
      final inBaselineY = y < baseline.height;
      final inCurrentY = y < current.height;

      for (var x = 0; x < width; x++) {
        final inBaselineX = inBaselineY && x < baseline.width;
        final inCurrentX = inCurrentY && x < current.width;

        if (inBaselineX && inCurrentX) {
          final p1 = baseline.getPixel(x, y);
          final p2 = current.getPixel(x, y);

          if (p1.r == p2.r && p1.g == p2.g && p1.b == p2.b && p1.a == p2.a) {
            continue;
          }

          final dr = p1.r - p2.r;
          final dg = p1.g - p2.g;
          final db = p1.b - p2.b;
          final da = p1.a - p2.a;

          final distSquared = (dr * dr) + (dg * dg) + (db * db) + (da * da);

          if (distSquared > thresholdDistanceSquared) {
            diffPixels++;
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
          }
        } else {
          // The images have different dimensions.
          diffPixels++;
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }

    if (diffPixels < minDiffPixels) {
      return PixelDiffResult(
        diffPixels: 0,
        totalPixels: totalPixels,
        diffPercentage: 0.0,
      );
    }

    // Render the mask only when the difference meets the threshold.
    final diffImg = img.Image(width: width, height: height);

    for (var y = 0; y < height; y++) {
      final inBaselineY = y < baseline.height;
      final inCurrentY = y < current.height;

      for (var x = 0; x < width; x++) {
        final inBaselineX = inBaselineY && x < baseline.width;
        final inCurrentX = inCurrentY && x < current.width;

        if (inBaselineX && inCurrentX) {
          final p1 = baseline.getPixel(x, y);
          final p2 = current.getPixel(x, y);

          final isIdentical =
              p1.r == p2.r && p1.g == p2.g && p1.b == p2.b && p1.a == p2.a;

          final bool isDiff;
          if (isIdentical) {
            isDiff = false;
          } else {
            final dr = p1.r - p2.r;
            final dg = p1.g - p2.g;
            final db = p1.b - p2.b;
            final da = p1.a - p2.a;
            final distSquared = (dr * dr) + (dg * dg) + (db * db) + (da * da);
            isDiff = distSquared > thresholdDistanceSquared;
          }

          if (isDiff) {
            diffImg.setPixelRgba(
              x,
              y,
              highlightR,
              highlightG,
              highlightB,
              highlightA,
            );
          } else {
            // Keep unchanged pixels visible in grayscale for context.
            final gray = ((0.299 * p1.r) + (0.587 * p1.g) + (0.114 * p1.b))
                .round();
            final dimmed = ((gray * 0.45) + 130).clamp(0, 255).toInt();
            diffImg.setPixelRgba(x, y, dimmed, dimmed, dimmed, 180);
          }
        } else {
          diffImg.setPixelRgba(
            x,
            y,
            highlightR,
            highlightG,
            highlightB,
            highlightA,
          );
        }
      }
    }

    final diffPercentage = (diffPixels / totalPixels) * 100.0;
    final boundingBox = DiffBoundingBox(
      minX: minX,
      minY: minY,
      maxX: maxX,
      maxY: maxY,
    );

    return PixelDiffResult(
      diffPixels: diffPixels,
      totalPixels: totalPixels,
      diffPercentage: diffPercentage,
      diffImage: diffImg,
      boundingBox: boundingBox,
    );
  }
}
