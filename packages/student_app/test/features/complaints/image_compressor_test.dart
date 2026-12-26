import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/complaints/application/image_compressor.dart';

void main() {
  test('returns input untouched when already under the limit', () async {
    final small = Uint8List(1024);
    final result = await compressUntilUnderLimit(
      small,
      maxBytes: 5 * 1024 * 1024,
      compress: (_, {required quality, required minWidth}) async =>
          Uint8List(0),
    );
    expect(identical(result, small), isTrue);
  });

  test('steps down until under the limit', () async {
    final big = Uint8List(10 * 1024 * 1024);
    final result = await compressUntilUnderLimit(
      big,
      maxBytes: 5 * 1024 * 1024,
      // Each call halves the size of the original input.
      compress: (data, {required quality, required minWidth}) async =>
          Uint8List(data.length ~/ 2),
    );
    expect(result.length, lessThanOrEqualTo(5 * 1024 * 1024));
  });

  test('throws when it cannot fit under the limit', () async {
    final big = Uint8List(10 * 1024 * 1024);
    expect(
      () => compressUntilUnderLimit(
        big,
        maxBytes: 5 * 1024 * 1024,
        // Never shrinks below the limit.
        compress: (data, {required quality, required minWidth}) async =>
            Uint8List(6 * 1024 * 1024),
      ),
      throwsA(isA<ImageTooLargeException>()),
    );
  });
}
