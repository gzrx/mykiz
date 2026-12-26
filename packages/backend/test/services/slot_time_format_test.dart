import 'package:backend/services/booking_service.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

void main() {
  group('BookingService.formatSlotTime', () {
    test('formats a postgres Time to HH:MM', () {
      expect(BookingService.formatSlotTime(Time(14, 5)), '14:05');
    });
    test('trims an HH:MM:SS string to HH:MM', () {
      expect(BookingService.formatSlotTime('09:30:00'), '09:30');
    });
  });
}
