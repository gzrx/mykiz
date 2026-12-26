import 'package:shared_core/shared_core.dart';
import 'package:test/test.dart';

void main() {
  // Slot starts 14:00 MYT, grace 15 before / 30 after → window [13:45, 14:30].
  DateTime slot(int h, int m) => DateTime(2026, 7, 5, h, m);

  group('classifyCheckinWindow', () {
    test('before window → beforeOpen with opens/closes at edges', () {
      final w = classifyCheckinWindow(
        slotStartMyt: slot(14, 0),
        graceBeforeMinutes: 15,
        graceAfterMinutes: 30,
        nowMyt: slot(13, 44),
      );
      expect(w.state, CheckinWindowState.beforeOpen);
      expect(w.opensAt, slot(13, 45));
      expect(w.closesAt, slot(14, 30));
    });

    test('at opensAt edge → open (inclusive)', () {
      final w = classifyCheckinWindow(
        slotStartMyt: slot(14, 0), graceBeforeMinutes: 15,
        graceAfterMinutes: 30, nowMyt: slot(13, 45));
      expect(w.state, CheckinWindowState.open);
    });

    test('at closesAt edge → open (inclusive)', () {
      final w = classifyCheckinWindow(
        slotStartMyt: slot(14, 0), graceBeforeMinutes: 15,
        graceAfterMinutes: 30, nowMyt: slot(14, 30));
      expect(w.state, CheckinWindowState.open);
    });

    test('after window → missed', () {
      final w = classifyCheckinWindow(
        slotStartMyt: slot(14, 0), graceBeforeMinutes: 15,
        graceAfterMinutes: 30, nowMyt: slot(14, 31));
      expect(w.state, CheckinWindowState.missed);
    });

    test('MYT boundary: 08:00 slot, 07:50 MYT now is beforeOpen '
        '(regression for UTC day-shift)', () {
      // At 07:50 MYT the UTC calendar day is the previous date; classifier
      // must judge purely on the MYT wall-clock values it is handed.
      final w = classifyCheckinWindow(
        slotStartMyt: slot(8, 0), graceBeforeMinutes: 5,
        graceAfterMinutes: 10, nowMyt: slot(7, 50));
      expect(w.state, CheckinWindowState.beforeOpen);
    });

    test('zero grace → single-instant open window at S', () {
      final w = classifyCheckinWindow(
        slotStartMyt: slot(9, 0), graceBeforeMinutes: 0,
        graceAfterMinutes: 0, nowMyt: slot(9, 0));
      expect(w.state, CheckinWindowState.open);
      expect(w.opensAt, slot(9, 0));
      expect(w.closesAt, slot(9, 0));
    });
  });
}
