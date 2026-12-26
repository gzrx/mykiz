import 'package:backend/services/directory_service.dart';
import 'package:test/test.dart';

void main() {
  group('validatePlaceInput', () {
    ({String? error}) run({
      String name = 'PTSL',
      String category = 'library',
      String shortDescription = 'Library',
      String fullDescription = 'Main library.',
      double latitude = 2.92,
      double longitude = 101.77,
    }) =>
        validatePlaceInput(
          name: name,
          category: category,
          shortDescription: shortDescription,
          fullDescription: fullDescription,
          latitude: latitude,
          longitude: longitude,
        );

    test('accepts valid input', () => expect(run().error, isNull));
    test('rejects blank name', () => expect(run(name: '  ').error, isNotNull));
    test('rejects unknown category',
        () => expect(run(category: 'nope').error, isNotNull));
    test('rejects blank short description',
        () => expect(run(shortDescription: '').error, isNotNull));
    test('rejects out-of-range latitude',
        () => expect(run(latitude: 999).error, isNotNull));
    test('rejects out-of-range longitude',
        () => expect(run(longitude: 999).error, isNotNull));
  });
}
