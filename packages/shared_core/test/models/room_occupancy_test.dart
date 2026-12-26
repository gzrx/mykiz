import 'package:shared_core/shared_core.dart';
import 'package:test/test.dart';

void main() {
  test('RoomOccupancy.fromJson maps occupancy endpoint shape', () {
    final json = {
      'roomId': '00000000-0000-4000-d100-000000000001',
      'roomNumber': 'A-101',
      'roomType': 'single',
      'total': 1,
      'occupied': 0,
    };
    final room = RoomOccupancy.fromJson(json);
    expect(room.roomId, json['roomId']);
    expect(room.roomNumber, 'A-101');
    expect(room.roomType, 'single');
    expect(room.total, 1);
    expect(room.occupied, 0);
  });

  test('RoomOccupancy.fromJson parses occupants when present', () {
    final json = {
      'roomId': '00000000-0000-4000-d100-000000000001',
      'roomNumber': 'A-101',
      'roomType': 'twin_sharing',
      'total': 2,
      'occupied': 1,
      'occupants': [
        {
          'studentId': '00000000-0000-4000-d100-0000000000aa',
          'name': 'Ali bin Ahmad',
          'bedLabel': 'A',
        },
      ],
    };
    final room = RoomOccupancy.fromJson(json);
    expect(room.occupants, hasLength(1));
    expect(room.occupants.first.studentId,
        '00000000-0000-4000-d100-0000000000aa');
    expect(room.occupants.first.name, 'Ali bin Ahmad');
    expect(room.occupants.first.bedLabel, 'A');
  });

  test('RoomOccupancy.fromJson defaults occupants to empty when absent', () {
    final room = RoomOccupancy.fromJson({
      'roomId': 'r1',
      'roomNumber': 'A-102',
      'roomType': 'single',
      'total': 1,
      'occupied': 0,
    });
    expect(room.occupants, isEmpty);
  });
}
