import 'package:backend/services/fee_accrual_logic.dart';
import 'package:test/test.dart';

void main() {
  DateTime d(int y, int m, int day) => DateTime(y, m, day);

  test('no rent periods before month 2 begins', () {
    expect(
      monthlyRentPeriods(
        tenancyStart: d(2026, 1, 10),
        tenancyEnd: d(2026, 6, 10),
        now: d(2026, 1, 20),
      ),
      isEmpty,
    );
  });

  test('month 2 appears once its calendar month starts', () {
    expect(
      monthlyRentPeriods(
        tenancyStart: d(2026, 1, 10),
        tenancyEnd: d(2026, 6, 10),
        now: d(2026, 2, 1),
      ),
      [d(2026, 2, 1)],
    );
  });

  test('accrues elapsed months, excludes future and month 1', () {
    expect(
      monthlyRentPeriods(
        tenancyStart: d(2026, 1, 10),
        tenancyEnd: d(2026, 6, 10),
        now: d(2026, 4, 15),
      ),
      [d(2026, 2, 1), d(2026, 3, 1), d(2026, 4, 1)],
    );
  });

  test('never past tenancy end month', () {
    expect(
      monthlyRentPeriods(
        tenancyStart: d(2026, 1, 10),
        tenancyEnd: d(2026, 3, 10),
        now: d(2026, 12, 1),
      ),
      [d(2026, 2, 1), d(2026, 3, 1)],
    );
  });
}
