import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const paths = [
    'assets/rooms/single/single-01.jpg',
    'assets/rooms/single/single-02.jpg',
    'assets/rooms/single/single-03.jpg',
    'assets/rooms/double/double-01.jpg',
    'assets/rooms/double/double-02.jpg',
    'assets/rooms/double/double-03.jpg',
    'assets/rooms/common/kiz-birds-eye.jpg',
    'assets/rooms/common/office-lobby.jpg',
    'assets/rooms/common/bathroom-sink.jpg',
    'assets/rooms/common/bathroom-faucets.jpg',
  ];

  test('all room assets are bundled and non-empty', () async {
    for (final p in paths) {
      final data = await rootBundle.load(p);
      expect(data.lengthInBytes, greaterThan(0), reason: 'missing/empty: $p');
    }
  });
}
