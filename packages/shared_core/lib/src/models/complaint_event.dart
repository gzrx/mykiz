import 'package:freezed_annotation/freezed_annotation.dart';

part 'complaint_event.freezed.dart';
part 'complaint_event.g.dart';

/// An append-only audit record of a complaint lifecycle event.
///
/// [eventType] is one of `created`, `updated`, `status_changed`. For status
/// changes, [fromStatus]/[toStatus] carry the transition and [note] may hold
/// an admin resolution note.
@freezed
class ComplaintEvent with _$ComplaintEvent {
  const factory ComplaintEvent({
    required String id,
    required String complaintId,
    required String actorId,
    required String actorRole,
    required String eventType,
    String? fromStatus,
    String? toStatus,
    String? note,
    required DateTime createdAt,
  }) = _ComplaintEvent;

  factory ComplaintEvent.fromJson(Map<String, dynamic> json) =>
      _$ComplaintEventFromJson(json);
}
