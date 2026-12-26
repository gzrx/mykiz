// packages/shared_core/test/util/myt_time_test.dart
import 'package:shared_core/shared_core.dart';
import 'package:test/test.dart';

void main() {
  group('toMyt', () {
    test('adds 8h to a UTC instant', () {
      final utc = DateTime.utc(2026, 1, 1, 20, 30); // 20:30 UTC
      final myt = toMyt(utc);
      expect(myt.year, 2026);
      expect(myt.month, 1);
      expect(myt.day, 2); // rolled past midnight MYT
      expect(myt.hour, 4);
      expect(myt.minute, 30);
    });

    test('treats a non-UTC input as its absolute instant first', () {
      // A DateTime flagged local is normalised via toUtc() before +8.
      final local = DateTime(2026, 1, 1, 12); // interpreted in test-runner TZ
      final myt = toMyt(local);
      expect(myt, local.toUtc().add(const Duration(hours: 8)));
    });
  });

  group('formatters', () {
    final instant = DateTime.utc(2026, 1, 1, 20, 5); // -> 2026-01-02 04:05 MYT
    test('formatMytDateTime', () {
      expect(formatMytDateTime(instant), '02/01/2026 04:05');
    });
    test('formatMytDate', () {
      expect(formatMytDate(instant), '2 Jan 2026');
    });
    test('formatMytTime', () {
      expect(formatMytTime(instant), '04:05');
    });
  });
}
