import 'package:student_app/core/util/geo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('distanceKm ~0 for identical points', () {
    expect(distanceKm(2.9297, 101.7776, 2.9297, 101.7776), closeTo(0, 0.001));
  });

  test('distanceKm matches known UKM->Kajang MRT (~3-9km)', () {
    final d = distanceKm(2.9297, 101.7776, 2.9946, 101.7900);
    expect(d, greaterThan(3));
    expect(d, lessThan(9));
  });
}
