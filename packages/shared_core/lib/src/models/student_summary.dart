import 'package:freezed_annotation/freezed_annotation.dart';

part 'student_summary.freezed.dart';
part 'student_summary.g.dart';

/// A lightweight student row for the admin student-management list.
/// Returned by GET /api/v1/admin/students. Excludes sensitive fields
/// (e.g. NRIC/passport) — those appear only on the detail endpoint.
@freezed
class StudentSummary with _$StudentSummary {
  const factory StudentSummary({
    required String userId,
    required String matric,
    required String name,
    String? email,
    String? programme,
    required bool isResident,
    String? photoKey,
  }) = _StudentSummary;

  factory StudentSummary.fromJson(Map<String, dynamic> json) =>
      _$StudentSummaryFromJson(json);
}
