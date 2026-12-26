import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Signature for a function that compresses [data] at the given JPEG [quality]
/// and maximum edge [minWidth]. Injectable so tests can avoid the native codec.
typedef Compressor = Future<Uint8List> Function(
  Uint8List data, {
  required int quality,
  required int minWidth,
});

/// Thrown when an image cannot be brought under the size limit.
class ImageTooLargeException implements Exception {
  const ImageTooLargeException();

  @override
  String toString() =>
      'ImageTooLargeException: image could not be compressed under the limit.';
}

Future<Uint8List> _defaultCompress(
  Uint8List data, {
  required int quality,
  required int minWidth,
}) {
  return FlutterImageCompress.compressWithList(
    data,
    quality: quality,
    minWidth: minWidth,
    minHeight: minWidth,
    format: CompressFormat.jpeg,
  );
}

/// Compresses [input] until it is at most [maxBytes], returning the result.
///
/// Returns [input] untouched when it is already small enough. Otherwise steps
/// JPEG quality down and shrinks the max edge across a bounded number of
/// attempts. Throws [ImageTooLargeException] if it still cannot fit.
Future<Uint8List> compressUntilUnderLimit(
  Uint8List input, {
  int maxBytes = 5 * 1024 * 1024,
  Compressor compress = _defaultCompress,
}) async {
  if (input.lengthInBytes <= maxBytes) return input;

  var quality = 90;
  var minWidth = 2000;
  Uint8List current = input;

  for (var attempt = 0; attempt < 8; attempt++) {
    current = await compress(input, quality: quality, minWidth: minWidth);
    if (current.lengthInBytes <= maxBytes) return current;
    quality = (quality - 15).clamp(20, 100);
    minWidth = (minWidth * 3) ~/ 4;
  }

  if (current.lengthInBytes > maxBytes) throw const ImageTooLargeException();
  return current;
}
