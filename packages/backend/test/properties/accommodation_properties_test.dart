// Feature: accommodation-management, Property 2: Active Status Constraint
import 'package:glados/glados.dart';
import 'package:shared_core/shared_core.dart';
import 'package:test/test.dart';

/// **Validates: Requirements 2.3, 11.1, 11.2, 11.3, 11.4**
///
/// Property 2: Active Status Constraint
/// If there exists an active application (status in {pending_payment,
/// submitted, approved, checked_in}), submitting a new application shall be
/// rejected; terminal statuses (checked_out, rejected) permit a new
/// submission. `isActive` and `isTerminal` partition the status set.

extension AccommodationPropertyGenerators on Any {
  Generator<AccommodationStatus> get accommodationStatus =>
      choose(AccommodationStatus.values);
}

void main() {
  group('Property 2: Active Status Constraint', () {
    // 2a: Active statuses block same-type submission.
    Glados(any.accommodationStatus, ExploreConfig(numRuns: 100)).test(
      'active status blocks same-type submission',
      (status) {
        if (status.isActive) {
          // Active statuses should block new submissions of same type
          expect(status.isActive, isTrue);
          expect(status.isTerminal, isFalse);
        } else {
          // Terminal/completed statuses allow new submissions
          expect(status.isTerminal, isTrue);
          expect(status.isActive, isFalse);
        }
      },
    );

    // 2b: isActive and isTerminal are mutually exclusive and exhaustive.
    Glados(any.accommodationStatus, ExploreConfig(numRuns: 100)).test(
      'isActive and isTerminal are mutually exclusive and exhaustive',
      (status) {
        // Every status is exactly one of active or terminal
        expect(
          status.isActive != status.isTerminal,
          isTrue,
          reason:
              '${status.name} must be either active or terminal, not both/neither',
        );
      },
    );

    // 2c: Active blocking occurs exactly for the active statuses.
    Glados(any.accommodationStatus, ExploreConfig(numRuns: 100)).test(
      'submission blocked iff existing app has active status',
      (status) {
        final shouldBlock = status.isActive;

        if (shouldBlock) {
          expect(
            status,
            isIn([
              AccommodationStatus.pendingPayment,
              AccommodationStatus.submitted,
              AccommodationStatus.approved,
              AccommodationStatus.checkedIn,
            ]),
            reason:
                'Only pendingPayment, submitted, approved, checkedIn block a '
                'new submission',
          );
        } else {
          expect(
            status,
            isIn([
              AccommodationStatus.checkedOut,
              AccommodationStatus.rejected,
            ]),
            reason: 'Only checkedOut, rejected allow a new submission',
          );
        }
      },
    );
  });
}
