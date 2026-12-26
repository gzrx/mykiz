// Property: a booking check-in token is redeemable IFF status == 'pending'
// AND now <= expires_at. Reuses the shared isCheckinTokenRedeemable gate.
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
  group('booking check-in token redeemability', () {
    Glados2(any.instant, any.tokenStatus, ExploreConfig(numRuns: 300)).test(
      'redeemable only when pending and not past expiry',
      (expiresAt, status) {
        final atExpiry = isCheckinTokenRedeemable(
          status: status,
          now: expiresAt,
          expiresAt: expiresAt,
        );
        expect(atExpiry, status == 'pending');

        final afterExpiry = isCheckinTokenRedeemable(
          status: status,
          now: expiresAt.add(const Duration(seconds: 1)),
          expiresAt: expiresAt,
        );
        expect(afterExpiry, isFalse);
      },
    );
  });
}
