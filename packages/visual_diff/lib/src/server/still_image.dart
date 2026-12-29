// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:typed_data';

/// Removes all frames after the first from an animated GIF, PNG, or WebP image.
///
/// Screenshots of an animated image otherwise depend on when they're taken.
/// Returns [bytes] unchanged for other formats and invalid images.
Uint8List keepFirstFrame(Uint8List bytes) =>
    _firstGifFrame(bytes) ??
    _firstPngFrame(bytes) ??
    _firstWebpFrame(bytes) ??
    bytes;

Uint8List? _firstGifFrame(Uint8List bytes) {
  if (bytes case [0x47, 0x49, 0x46, 0x38, ...] when bytes.length > 13) {
    // Color tables contain 3 bytes for each color.
    int colorTableLength(int flags) =>
        flags & 0x80 != 0 ? 3 << ((flags & 0x07) + 1) : 0;

    // Skip the header and the global color table.
    var offset = 13 + colorTableLength(bytes[10]);
    while (offset + 10 < bytes.length) {
      final isImage = bytes[offset] == 0x2C;
      if (isImage) {
        // Skip the image's size, color table, and minimum code size.
        offset += 11 + colorTableLength(bytes[offset + 9]);
      } else if (bytes[offset] == 0x21) {
        offset += 2;
      } else {
        return null;
      }

      // The data is in blocks that start with their length.
      while (offset < bytes.length && bytes[offset] != 0) {
        offset += bytes[offset] + 1;
      }
      offset++;
      if (offset >= bytes.length) return null;

      if (isImage) {
        // End the file after the image.
        return bytes.sublist(0, offset + 1)..[offset] = 0x3B;
      }
    }
  }
  return null;
}

Uint8List? _firstPngFrame(Uint8List bytes) {
  if (bytes case [0x89, 0x50, 0x4E, 0x47, ...]) {
    final data = ByteData.sublistView(bytes);
    var offset = 8;
    while (offset + 8 <= bytes.length) {
      // Each chunk also has a length, a name, and a checksum.
      final end = offset + data.getUint32(offset) + 12;
      switch (_chunkName(bytes, offset + 4)) {
        case 'IDAT':
          return null;
        case 'acTL' when end <= bytes.length:
          // Without this chunk, browsers show only the default image.
          return Uint8List(bytes.length - (end - offset))
            ..setRange(0, offset, bytes)
            ..setRange(offset, bytes.length - (end - offset), bytes, end);
      }
      offset = end;
    }
  }
  return null;
}

Uint8List? _firstWebpFrame(Uint8List bytes) {
  if (bytes.length < 12 ||
      _chunkName(bytes, 0) != 'RIFF' ||
      _chunkName(bytes, 8) != 'WEBP') {
    return null;
  }

  final data = ByteData.sublistView(bytes);
  var offset = 12;
  while (offset + 8 <= bytes.length) {
    final isFrame = _chunkName(bytes, offset) == 'ANMF';
    // Chunks are padded to an even length.
    final length = data.getUint32(offset + 4, Endian.little);
    offset += 8 + length + (length & 1);

    if (isFrame && offset <= bytes.length) {
      final frame = bytes.sublist(0, offset);
      ByteData.sublistView(frame).setUint32(4, offset - 8, Endian.little);
      return frame;
    }
  }
  return null;
}

String _chunkName(Uint8List bytes, int offset) =>
    String.fromCharCodes(bytes, offset, offset + 4);
