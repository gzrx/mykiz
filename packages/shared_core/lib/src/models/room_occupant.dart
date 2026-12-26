import 'package:freezed_annotation/freezed_annotation.dart';

part 'room_occupant.freezed.dart';
part 'room_occupant.g.dart';

/// A single occupant of a bed, as returned nested in a [RoomOccupancy] from
/// GET /api/v1/accommodation/occupancy. Identifies the resident student and
/// which bed they hold, so the admin occupancy view can link to the student.
@freezed
class RoomOccupant with _$RoomOccupant {
  const factory RoomOccupant({
    required String studentId,
    required String name,
    required String bedLabel,
  }) = _RoomOccupant;

  factory RoomOccupant.fromJson(Map<String, dynamic> json) =>
      _$RoomOccupantFromJson(json);
}
