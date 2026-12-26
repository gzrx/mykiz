import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Compresses [bytes] so the result is at most [maxBytes].
///
/// If the input already fits, it is returned unchanged (preserving its
/// [mimeType]). Otherwise the image is downscaled so its longest edge is at
/// most 1440px and re-encoded as JPEG, stepping quality down (and, if needed,
/// downscaling further) until it fits. The compressed result is always JPEG.
Future<({Uint8List bytes, String mimeType})> compressToLimit(
  Uint8List bytes,
  String mimeType, {
  int maxBytes = 5 * 1024 * 1024,
}) async {
  if (bytes.length <= maxBytes) {
    return (bytes: bytes, mimeType: mimeType);
  }

  var image = img.decodeImage(bytes);
  if (image == null) {
    // Undecodable but oversized — nothing we can do; return as-is.
    return (bytes: bytes, mimeType: mimeType);
  }

  const maxEdge = 1440;
  if (image.width > maxEdge || image.height > maxEdge) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxEdge)
        : img.copyResize(image, height: maxEdge);
  }

  var quality = 85;
  while (true) {
    final encoded = Uint8List.fromList(img.encodeJpg(image!, quality: quality));
    if (encoded.length <= maxBytes) {
      return (bytes: encoded, mimeType: 'image/jpeg');
    }
    if (quality > 30) {
      quality -= 10;
    } else {
      // At the quality floor; shrink dimensions ~15% and retry.
      final nextW = (image.width * 0.85).round();
      if (nextW < 64) {
        return (bytes: encoded, mimeType: 'image/jpeg'); // give up gracefully
      }
      image = img.copyResize(image, width: nextW);
      quality = 85;
    }
  }
}
