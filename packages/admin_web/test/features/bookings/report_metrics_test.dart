import 'package:admin_web/features/bookings/presentation/report_metrics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('rates', () {
    test('completionRate is completed over resolved', () {
      expect(completionRate(completed: 7, noShow: 2, cancelled: 1), 0.7);
    });
    test('noShowRate is noShow over resolved', () {
      expect(noShowRate(completed: 7, noShow: 2, cancelled: 1), 0.2);
    });
    test('zero resolved -> 0, no divide by zero', () {
      expect(completionRate(completed: 0, noShow: 0, cancelled: 0), 0);
      expect(noShowRate(completed: 0, noShow: 0, cancelled: 0), 0);
    });
  });

  group('zeroFillTrend', () {
    test('fills every day in range, missing days are zero', () {
      final raw = [
        {'date': '2026-07-17', 'total': 3, 'completed': 2, 'noShow': 1},
        {'date': '2026-07-19', 'total': 5, 'completed': 5, 'noShow': 0},
      ];
      final out = zeroFillTrend(
        raw,
        DateTime(2026, 7, 17),
        DateTime(2026, 7, 19),
      );
      expect(out, hasLength(3));
      expect(out[0].total, 3);
      expect(out[1].date, DateTime(2026, 7, 18));
      expect(out[1].total, 0);
      expect(out[2].total, 5);
    });
  });

  group('utilizationBand', () {
    test('thresholds', () {
      expect(utilizationBand(95), UtilizationBand.saturated);
      expect(utilizationBand(90), UtilizationBand.saturated);
      expect(utilizationBand(60), UtilizationBand.high);
      expect(utilizationBand(30), UtilizationBand.moderate);
      expect(utilizationBand(0), UtilizationBand.idle);
    });
  });
}
