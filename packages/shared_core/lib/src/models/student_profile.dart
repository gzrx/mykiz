import 'package:freezed_annotation/freezed_annotation.dart';

part 'student_profile.freezed.dart';
part 'student_profile.g.dart';

/// A student's full profile: identity + personal + studies, plus derived
/// read-only accommodation. Returned by GET /api/v1/students/me and
/// GET /api/v1/admin/students/:id.
@freezed
class StudentProfile with _$StudentProfile {
  const factory StudentProfile({
    required String userId,
    required String matric,
    required String name,
    required String email,
    String? phone,
    String? nationality,
    String? idDocument,
    String? idDocumentType, // 'nric' | 'passport'
    String? programme,
    String? faculty,
    String? studyLevel, // foundation | diploma | undergraduate | postgraduate
    int? studyYear,
    int? studySemester,
    String? photoKey,
    required StudentAccommodation accommodation,
  }) = _StudentProfile;

  factory StudentProfile.fromJson(Map<String, dynamic> json) =>
      _$StudentProfileFromJson(json);
}

/// Read-only accommodation summary derived from the student's approved /
/// checked-in accommodation application. Not stored on the profile.
@freezed
class StudentAccommodation with _$StudentAccommodation {
  const factory StudentAccommodation({
    required bool isResident,
    String? block,
    String? room,
    String? bed,
    String? applicationStatus,
  }) = _StudentAccommodation;

  factory StudentAccommodation.fromJson(Map<String, dynamic> json) =>
      _$StudentAccommodationFromJson(json);
}
