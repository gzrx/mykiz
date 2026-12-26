import 'package:backend/services/booking_service.dart';
import 'package:shared_core/shared_core.dart';
import 'package:test/test.dart';

void main() {
  DateTime myt(int h, int m) => DateTime(2026, 7, 5, h, m);

  test('open at slot start with symmetric grace', () {
    final w = BookingService.decideCheckin(
        slotStartMyt: myt(14, 0),
        graceBeforeMinutes: 10,
        graceAfterMinutes: 10,
        nowMyt: myt(14, 0));
    expect(w.state, CheckinWindowState.open);
  });

  test('missed after grace_after', () {
    final w = BookingService.decideCheckin(
        slotStartMyt: myt(14, 0),
        graceBeforeMinutes: 10,
        graceAfterMinutes: 10,
        nowMyt: myt(14, 11));
    expect(w.state, CheckinWindowState.missed);
  });

  test('early morning slot judged in MYT, not UTC', () {
    // 07:30 MYT now, 08:00 slot, grace 15/15 → beforeOpen (07:45 opens).
    final w = BookingService.decideCheckin(
        slotStartMyt: myt(8, 0),
        graceBeforeMinutes: 15,
        graceAfterMinutes: 15,
        nowMyt: myt(7, 30));
    expect(w.state, CheckinWindowState.beforeOpen);
    expect(w.opensAt, myt(7, 45));
  });
}
