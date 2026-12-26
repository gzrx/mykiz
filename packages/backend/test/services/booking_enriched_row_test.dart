import 'package:backend/services/booking_service.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 7, 5);
  test('rowToBooking reads facility name + slot times when present', () {
    final row = <Object?>[
      'id', 'REF', 'stu', 'fac', 'slot', now, 'confirmed', null, null, now, now,
      'Ada Lovelace', 'A123', 'photo.jpg', // 11-13 student join
      'Badminton A', '14:00:00', '15:00:00', // 14-16 facility+slot join
    ];
    final b = BookingService.rowToBookingForTest(row);
    expect(b.facilityName, 'Badminton A');
    expect(b.slotStartTime, '14:00');
    expect(b.slotEndTime, '15:00');
    expect(b.studentName, 'Ada Lovelace');
  });

  test('rowToBooking leaves enriched fields null for short rows', () {
    final row = <Object?>[
      'id', 'REF', 'stu', 'fac', 'slot', now, 'confirmed', null, null, now, now,
    ];
    final b = BookingService.rowToBookingForTest(row);
    expect(b.facilityName, isNull);
    expect(b.slotStartTime, isNull);
  });
}
