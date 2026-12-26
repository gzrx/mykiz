// Property: a checkin token is redeemable IFF status == 'pending'
// AND now <= expires_at. Mirrors AccommodationService redeem gating.
import 'package:backend/services/accommodation_service.dart';
import 'package:glados/glados.dart';
import 'package:test/test.dart';

extension _TokenGenerators on Any {
  Generator<DateTime> get instant => simple(
        generate: (random, size) {
          final base = DateTime.utc(2026, 1, 1);
          final secOffset =
              random.nextInt(2 * 365 * 24 * 3600) - (365 * 24 * 3600);
          return base.add(Duration(seconds: secOffset));
        },
        shrink: (input) => [],
      );

  Generator<String> get tokenStatus => choose(['pending', 'used', 'expired']);
}

void main() {
  group('isCheckinTokenRedeemable', () {
    Glados2(any.instant, any.tokenStatus, ExploreConfig(numRuns: 300)).test(
      'redeemable only when pending and not past expiry',
      (expiresAt, status) {
        // now exactly at expiry: still redeemable (inclusive boundary)
        final atExpiry = isCheckinTokenRedeemable(
          status: status,
          now: expiresAt,
          expiresAt: expiresAt,
        );
        expect(atExpiry, status == 'pending');

        // one second after expiry: never redeemable
        final afterExpiry = isCheckinTokenRedeemable(
          status: status,
          now: expiresAt.add(const Duration(seconds: 1)),
          expiresAt: expiresAt,
        );
        expect(afterExpiry, isFalse);

        // one second before expiry: redeemable iff pending
        final beforeExpiry = isCheckinTokenRedeemable(
          status: status,
          now: expiresAt.subtract(const Duration(seconds: 1)),
          expiresAt: expiresAt,
        );
        expect(beforeExpiry, status == 'pending');
      },
    );
  });
}
