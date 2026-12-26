import 'package:shared_core/shared_core.dart';
import 'package:test/test.dart';

void main() {
  test('Complaint round-trips imageKeys, category, resolutionNote', () {
    final json = {
      'id': 'c1',
      'studentId': 's1',
      'description': 'd',
      'location': 'l',
      'imageKeys': ['a.jpg', 'b.jpg'],
      'category': 'plumbing',
      'resolutionNote': 'fixed',
      'status': 'resolved',
      'createdAt': '2026-07-03T00:00:00.000Z',
      'updatedAt': '2026-07-03T00:00:00.000Z',
    };
    final c = Complaint.fromJson(json);
    expect(c.imageKeys, ['a.jpg', 'b.jpg']);
    expect(c.category, 'plumbing');
    expect(c.resolutionNote, 'fixed');
    expect(c.toJson()['imageKeys'], ['a.jpg', 'b.jpg']);
  });

  test('Complaint defaults imageKeys to empty list when absent', () {
    final c = Complaint.fromJson({
      'id': 'c1',
      'studentId': 's1',
      'description': 'd',
      'location': 'l',
      'category': 'other',
      'status': 'submitted',
      'createdAt': '2026-07-03T00:00:00.000Z',
      'updatedAt': '2026-07-03T00:00:00.000Z',
    });
    expect(c.imageKeys, isEmpty);
    expect(c.resolutionNote, isNull);
  });

  test('ComplaintEvent parses a status change', () {
    final e = ComplaintEvent.fromJson({
      'id': 'e1',
      'complaintId': 'c1',
      'actorId': 'a1',
      'actorRole': 'admin',
      'eventType': 'status_changed',
      'fromStatus': 'submitted',
      'toStatus': 'in_progress',
      'note': null,
      'createdAt': '2026-07-03T00:00:00.000Z',
    });
    expect(e.eventType, 'status_changed');
    expect(e.toStatus, 'in_progress');
    expect(e.actorRole, 'admin');
  });
}
