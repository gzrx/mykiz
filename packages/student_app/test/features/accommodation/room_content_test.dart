import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/accommodation/presentation/room_content.dart';

void main() {
  test('single content is populated and bathroom is private', () {
    final c = RoomContent.of('single');
    expect(c.heroAsset, c.galleryAssets.first);
    expect(c.galleryAssets.length, greaterThanOrEqualTo(4));
    expect(c.description, isNotEmpty);
    expect(c.features, isNotEmpty);
    expect(c.amenities, contains('Own Bathroom'));
    expect(c.amenities, isNot(contains('Shared Bathroom')));
  });

  test('twin_sharing content is populated and bathroom is shared', () {
    final c = RoomContent.of('twin_sharing');
    expect(c.heroAsset, c.galleryAssets.first);
    expect(c.amenities, contains('Shared Bathroom'));
    expect(c.amenities, isNot(contains('Own Bathroom')));
  });

  test('unknown room type throws', () {
    expect(() => RoomContent.of('penthouse'), throwsArgumentError);
  });
}
