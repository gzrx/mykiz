import 'package:freezed_annotation/freezed_annotation.dart';

part 'faculty.freezed.dart';
part 'faculty.g.dart';

/// A faculty with its nested programmes. Drives the faculty -> programme
/// dependent dropdowns. Returned by GET /api/v1/reference/faculties.
@freezed
class Faculty with _$Faculty {
  const factory Faculty({
    required String id,
    required String name,
    @Default(<Programme>[]) List<Programme> programmes,
  }) = _Faculty;

  factory Faculty.fromJson(Map<String, dynamic> json) =>
      _$FacultyFromJson(json);
}

/// A programme offered by a faculty.
@freezed
class Programme with _$Programme {
  const factory Programme({
    required String id,
    required String name,
  }) = _Programme;

  factory Programme.fromJson(Map<String, dynamic> json) =>
      _$ProgrammeFromJson(json);
}
