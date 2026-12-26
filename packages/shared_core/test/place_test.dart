import 'package:shared_core/shared_core.dart';
import 'package:test/test.dart';

void main() {
  test('Place.fromJson parses category wire + images + nullable fields', () {
    final json = {
      'id': 'p1',
      'name': 'PTSL',
      'category': 'library',
      'shortDescription': 'Main library',
      'fullDescription': 'Perpustakaan Tun Sri Lanang.',
      'amenities': ['wifi', 'study rooms'],
      'openingHours': '9-5',
      'contactPhone': null,
      'contactWebsite': null,
      'latitude': 2.9297,
      'longitude': 101.7776,
      'coverObjectKey': 'places/x.jpg',
      'images': [
        {'id': 'i1', 'objectKey': 'places/x.jpg', 'position': 0},
      ],
      'isActive': true,
      'position': 0,
      'createdAt': '2026-07-03T00:00:00Z',
      'updatedAt': '2026-07-03T00:00:00Z',
    };
    final place = Place.fromJson(json);
    expect(place.category, PlaceCategory.library);
    expect(place.amenities, ['wifi', 'study rooms']);
    expect(place.images.single.objectKey, 'places/x.jpg');
  });

  test('PlaceCategory.fromWire falls back to services', () {
    expect(PlaceCategory.fromWire('bogus'), PlaceCategory.services);
  });
}
