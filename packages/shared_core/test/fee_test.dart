import 'package:shared_core/shared_core.dart';
import 'package:test/test.dart';

void main() {
  test('Fee.fromJson round-trips a deposit row (null periodMonth)', () {
    final json = {
      'id': 'fee-1',
      'applicationId': 'app-1',
      'studentId': 'student-1',
      'kind': 'deposit',
      'periodMonth': null,
      'amount': 200.0,
      'currency': 'MYR',
      'status': 'unpaid',
      'paidAt': null,
      'refundedAt': null,
      'createdAt': '2026-07-03T00:00:00Z',
    };
    final fee = Fee.fromJson(json);
    expect(fee.id, 'fee-1');
    expect(fee.kind, 'deposit');
    expect(fee.periodMonth, null);
    expect(fee.amount, 200.0);
    expect(fee.status, 'unpaid');
    expect(fee.paidAt, null);
    expect(FeeKind.fromDb(fee.kind), FeeKind.deposit);
    expect(FeeStatus.fromDb(fee.status), FeeStatus.unpaid);
  });

  test('Fee.fromJson round-trips a monthly_rent row', () {
    final json = {
      'id': 'fee-2',
      'applicationId': 'app-1',
      'studentId': 'student-1',
      'kind': 'monthly_rent',
      'periodMonth': '2026-08-01T00:00:00Z',
      'amount': 680.0,
      'currency': 'MYR',
      'status': 'paid',
      'paidAt': '2026-08-02T00:00:00Z',
      'refundedAt': null,
      'createdAt': '2026-07-03T00:00:00Z',
    };
    final fee = Fee.fromJson(json);
    expect(fee.kind, 'monthly_rent');
    expect(fee.periodMonth, DateTime.parse('2026-08-01T00:00:00Z'));
    expect(fee.status, 'paid');
    expect(fee.paidAt, DateTime.parse('2026-08-02T00:00:00Z'));
    expect(FeeKind.fromDb(fee.kind), FeeKind.monthlyRent);
    expect(FeeStatus.fromDb(fee.status), FeeStatus.paid);
  });
}
