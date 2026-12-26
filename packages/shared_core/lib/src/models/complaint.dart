import 'package:freezed_annotation/freezed_annotation.dart';

part 'complaint.freezed.dart';
part 'complaint.g.dart';

@freezed
class Complaint with _$Complaint {
  const factory Complaint({
    required String id,
    required String studentId,
    required String description,
    required String location,
    @Default(<String>[]) List<String> imageKeys,
    required String category,
    String? resolutionNote,
    required String status,
    required DateTime createdAt,
    required DateTime updatedAt,
    // Joined fields (nullable, populated in admin responses)
    String? studentName,
    String? studentMatric,
  }) = _Complaint;

  factory Complaint.fromJson(Map<String, dynamic> json) =>
      _$ComplaintFromJson(json);
}
