import 'package:backend/services/booking_service.dart';
import 'package:test/test.dart';

void main() {
  group('pivotFacilityAnalytics', () {
    test('groups rows by facility and sums per-status counts', () {
      final rows = <List<Object?>>[
        ['f1', 'Futsal Court', 'completed', 30],
        ['f1', 'Futsal Court', 'no_show', 5],
        ['f1', 'Futsal Court', 'confirmed', 3],
        ['f2', 'Study Room', 'completed', 10],
      ];
      final out = BookingService.pivotFacilityAnalytics(rows);
      expect(out, hasLength(2));
      final futsal = out.firstWhere((e) => e.facilityId == 'f1');
      expect(futsal.completed, 30);
      expect(futsal.noShow, 5);
      expect(futsal.confirmed, 3);
      expect(futsal.total, 38);
    });

    test('sorts by total desc, tie-break by name asc', () {
      final rows = <List<Object?>>[
        ['f2', 'Study Room', 'completed', 10],
        ['f1', 'Futsal Court', 'completed', 40],
        ['f3', 'Alpha Hall', 'completed', 10],
      ];
      final out = BookingService.pivotFacilityAnalytics(rows);
      expect(out.map((e) => e.facilityId).toList(), ['f1', 'f3', 'f2']);
    });

    test('ignores unknown statuses without crashing', () {
      final rows = <List<Object?>>[
        ['f1', 'Futsal Court', 'weird_status', 9],
        ['f1', 'Futsal Court', 'completed', 1],
      ];
      final out = BookingService.pivotFacilityAnalytics(rows);
      expect(out.single.completed, 1);
      // unknown statuses still counted in total
      expect(out.single.total, 10);
    });

    test('empty rows -> empty list', () {
      expect(BookingService.pivotFacilityAnalytics(const []), isEmpty);
    });
  });

  group('pivotBookingTrend', () {
    test('groups by date, sums total, breaks out completed/no_show', () {
      final rows = <List<Object?>>[
        ['2026-07-17', 'completed', 2],
        ['2026-07-17', 'no_show', 1],
        ['2026-07-17', 'confirmed', 3],
        ['2026-07-18', 'completed', 4],
      ];
      final out = BookingService.pivotBookingTrend(rows);
      expect(out.map((e) => e.date).toList(), ['2026-07-17', '2026-07-18']);
      expect(out[0].total, 6);
      expect(out[0].completed, 2);
      expect(out[0].noShow, 1);
      expect(out[1].total, 4);
    });

    test('sorts dates ascending regardless of input order', () {
      final rows = <List<Object?>>[
        ['2026-07-20', 'completed', 1],
        ['2026-07-18', 'completed', 1],
      ];
      final out = BookingService.pivotBookingTrend(rows);
      expect(out.map((e) => e.date).toList(), ['2026-07-18', '2026-07-20']);
    });

    test('empty rows -> empty list', () {
      expect(BookingService.pivotBookingTrend(const []), isEmpty);
    });
  });
}
