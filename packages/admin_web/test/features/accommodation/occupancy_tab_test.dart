import 'package:admin_web/features/accommodation/data/accommodation_repository.dart';
import 'package:admin_web/features/accommodation/presentation/occupancy_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';

import 'fake_accommodation_repository.dart';

class _Repo extends FakeAccommodationRepository {
  @override
  Future<List<Block>> listBlocks() async =>
      const [Block(id: 'b1', name: 'Block A', isActive: true, rooms: [])];

  @override
  Future<List<RoomOccupancy>> getOccupancy(String blockId) async => const [
        RoomOccupancy(
          roomId: 'r1',
          roomNumber: 'A-101',
          roomType: 'twin_sharing',
          total: 2,
          occupied: 1,
          occupants: [
            RoomOccupant(studentId: 's1', name: 'Ali', bedLabel: 'A'),
          ],
        ),
      ];
}

void main() {
  testWidgets('shows room and its occupant when a block is selected',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        accommodationRepositoryProvider.overrideWithValue(_Repo()),
      ],
      child: const MaterialApp(home: Scaffold(body: OccupancyTab())),
    ));
    await tester.pumpAndSettle();

    // Select the block in the master list.
    await tester.tap(find.text('Block A'));
    await tester.pumpAndSettle();

    expect(find.text('A-101'), findsOneWidget);
    // Expand the room row to reveal occupants.
    await tester.tap(find.text('A-101'));
    await tester.pumpAndSettle();
    expect(find.text('Ali'), findsOneWidget);
    expect(find.textContaining('Bed A'), findsNothing);
  });
}
