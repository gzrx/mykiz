import 'dart:typed_data';

import 'package:admin_web/features/announcements/data/image_compressor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('returns input unchanged when already under limit', () async {
    final small =
        Uint8List.fromList(img.encodeJpg(img.Image(width: 4, height: 4)));
    final out =
        await compressToLimit(small, 'image/jpeg', maxBytes: 5 * 1024 * 1024);
    expect(out.bytes, small);
    expect(out.mimeType, 'image/jpeg');
  });

  test('shrinks oversized image below the limit and returns JPEG', () async {
    // Build a large, noisy image that encodes big as PNG.
    final big = img.Image(width: 2000, height: 2000);
    for (var y = 0; y < big.height; y++) {
      for (var x = 0; x < big.width; x++) {
        big.setPixelRgb(x, y, (x * 7) % 256, (y * 13) % 256, (x * y) % 256);
      }
    }
    final pngBytes = Uint8List.fromList(img.encodePng(big));
    // Force the compression path by setting the limit well below the input.
    final limit = pngBytes.length ~/ 2;
    final out = await compressToLimit(pngBytes, 'image/png', maxBytes: limit);
    expect(out.bytes.length, lessThanOrEqualTo(limit));
    expect(out.mimeType, 'image/jpeg');
    expect(img.decodeImage(out.bytes), isNotNull); // still a valid image
  });
}
