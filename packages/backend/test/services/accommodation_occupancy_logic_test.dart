import 'package:backend/services/accommodation_structure_logic.dart';
import 'package:test/test.dart';

void main() {
  group('aggregateOccupancy', () {
    test('room with one occupied and one vacant bed', () {
      final rows = [
        const OccupancyRow(
          roomId: 'r1', roomNumber: 'A-101', roomType: 'twin_sharing',
          bedId: 'b1', bedOccupied: true,
          occupantStudentId: 's1', occupantName: 'Ali',
          occupantBedLabel: 'A',
        ),
        const OccupancyRow(
          roomId: 'r1', roomNumber: 'A-101', roomType: 'twin_sharing',
          bedId: 'b2', bedOccupied: false,
        ),
      ];
      final out = aggregateOccupancy(rows);
      expect(out, hasLength(1));
      expect(out.first['total'], 2);
      expect(out.first['occupied'], 1);
      final occ = out.first['occupants'] as List;
      expect(occ, hasLength(1));
      expect(occ.first, {'studentId': 's1', 'name': 'Ali', 'bedLabel': 'A'});
    });

    test('room with no beds yields total 0 and empty occupants', () {
      final rows = [
        const OccupancyRow(
          roomId: 'r2', roomNumber: 'A-102', roomType: 'single',
          bedId: null,
        ),
      ];
      final out = aggregateOccupancy(rows);
      expect(out.single['total'], 0);
      expect(out.single['occupied'], 0);
      expect(out.single['occupants'], isEmpty);
    });

    test('bed occupied but no matching application contributes no occupant', () {
      // e.g. a stale is_occupied bed with no approved/checked_in application
      final rows = [
        const OccupancyRow(
          roomId: 'r3', roomNumber: 'A-103', roomType: 'single',
          bedId: 'b9', bedOccupied: true,
        ),
      ];
      final out = aggregateOccupancy(rows);
      expect(out.single['occupied'], 1);
      expect(out.single['occupants'], isEmpty);
    });

    test('preserves room order and groups multiple rooms', () {
      final rows = [
        const OccupancyRow(
            roomId: 'r1', roomNumber: 'A-101', roomType: 'single',
            bedId: 'b1', bedOccupied: false),
        const OccupancyRow(
            roomId: 'r2', roomNumber: 'A-102', roomType: 'single',
            bedId: 'b2', bedOccupied: true,
            occupantStudentId: 's2', occupantName: 'Siti',
            occupantBedLabel: 'A'),
      ];
      final out = aggregateOccupancy(rows);
      expect(out.map((r) => r['roomId']), ['r1', 'r2']);
    });
  });
}
