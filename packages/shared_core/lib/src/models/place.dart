import 'package:freezed_annotation/freezed_annotation.dart';

import 'place_category.dart';
import 'place_image_ref.dart';

part 'place.freezed.dart';
part 'place.g.dart';

/// JSON <-> [PlaceCategory] using the lowercase wire form.
class PlaceCategoryConverter implements JsonConverter<PlaceCategory, String> {
  const PlaceCategoryConverter();

  @override
  PlaceCategory fromJson(String json) => PlaceCategory.fromWire(json);

  @override
  String toJson(PlaceCategory object) => object.wire;
}

@freezed
class Place with _$Place {
  const factory Place({
    required String id,
    required String name,
    @PlaceCategoryConverter() required PlaceCategory category,
    required String shortDescription,
    required String fullDescription,
    required List<String> amenities,
    String? openingHours,
    String? contactPhone,
    String? contactWebsite,
    required double latitude,
    required double longitude,
    String? coverObjectKey,
    @Default(<PlaceImageRef>[]) List<PlaceImageRef> images,
    required bool isActive,
    required int position,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _Place;

  factory Place.fromJson(Map<String, dynamic> json) => _$PlaceFromJson(json);
}
