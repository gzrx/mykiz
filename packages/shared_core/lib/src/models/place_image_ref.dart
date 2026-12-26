import 'package:freezed_annotation/freezed_annotation.dart';

part 'place_image_ref.freezed.dart';
part 'place_image_ref.g.dart';

@freezed
class PlaceImageRef with _$PlaceImageRef {
  const factory PlaceImageRef({
    required String id,
    required String objectKey,
    required int position,
  }) = _PlaceImageRef;

  factory PlaceImageRef.fromJson(Map<String, dynamic> json) =>
      _$PlaceImageRefFromJson(json);
}
