// Feature: mykiz-platform, Property 17: Complaint deletion protection
import 'package:glados/glados.dart';
import 'package:test/test.dart';

import 'package:backend/services/complaint_service.dart';

/// **Validates: Requirements 9.x (revised)**
///
/// Complaints can no longer be deleted, and content edits are permitted only
/// while a complaint is `submitted` and only by its owner (enforced in
/// [ComplaintService.update] against the database — covered by integration
/// testing). This suite locks the invariant that remains pure and
/// DB-independent: deletion is always rejected with 403 FORBIDDEN.

extension ComplaintGenerators on Any {
  Generator<String> get complaintStatus =>
      choose(['submitted', 'in_progress', 'resolved']);

  Generator<String> get complaintDescription => simple(
        generate: (random, size) {
          final length = random.nextInt(999) + 1;
          const chars =
              'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,!?';
          return List.generate(
            length,
            (_) => chars[random.nextInt(chars.length)],
          ).join();
        },
        shrink: (input) => [],
      );

  Generator<String> get uuid => simple(
        generate: (random, size) {
          const chars = 'abcdef0123456789';
          final segments = [8, 4, 4, 4, 12];
          final parts = segments.map((len) {
            return List.generate(
              len,
              (_) => chars[random.nextInt(chars.length)],
            ).join();
          });
          return parts.join('-');
        },
        shrink: (input) => [],
      );
}

void main() {
  late ComplaintService service;

  setUp(() {
    service = ComplaintService();
  });

  group('Complaint deletion protection', () {
    // rejectDeletion() is unconditional — no status bypasses it.
    Glados(any.complaintStatus, ExploreConfig(numRuns: 100)).test(
      'rejectDeletion() throws FORBIDDEN for any complaint status',
      (status) {
        expect(
          () => service.rejectDeletion(),
          throwsA(
            isA<ComplaintException>()
                .having((e) => e.code, 'code', equals('FORBIDDEN'))
                .having((e) => e.statusCode, 'statusCode', equals(403)),
          ),
          reason:
              'rejectDeletion() must throw FORBIDDEN (403) for status "$status"',
        );
      },
    );

    // rejectDeletion() is unconditional regardless of complaint data.
    Glados2(
      any.complaintDescription,
      any.uuid,
      ExploreConfig(numRuns: 100),
    ).test(
      'rejectDeletion() is unconditional regardless of complaint data',
      (description, studentId) {
        expect(
          () => service.rejectDeletion(),
          throwsA(
            isA<ComplaintException>()
                .having((e) => e.code, 'code', equals('FORBIDDEN'))
                .having((e) => e.statusCode, 'statusCode', equals(403))
                .having(
                  (e) => e.message,
                  'message',
                  contains('cannot be deleted'),
                ),
          ),
        );
      },
    );
  });
}
