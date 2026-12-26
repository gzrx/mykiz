import 'package:backend/services/booking_service.dart';
import 'package:shared_core/shared_core.dart';
import 'package:test/test.dart';

void main() {
  DateTime myt(int h, int m) => DateTime(2026, 7, 5, h, m);
  CheckinWindowState stateAt(int h, int m) => BookingService.decideCheckin(
        slotStartMyt: myt(14, 0),
        graceBeforeMinutes: 10,
        graceAfterMinutes: 10,
        nowMyt: myt(h, m),
      ).state;

  test('mint gate: before window is beforeOpen (refuse)', () {
    expect(stateAt(13, 40), CheckinWindowState.beforeOpen);
  });
  test('mint gate: inside window is open (mint)', () {
    expect(stateAt(14, 5), CheckinWindowState.open);
  });
  test('mint gate: after window is missed (refuse + no_show)', () {
    expect(stateAt(14, 30), CheckinWindowState.missed);
  });
}
