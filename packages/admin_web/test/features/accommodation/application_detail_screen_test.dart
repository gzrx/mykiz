import 'package:admin_web/features/accommodation/data/accommodation_repository.dart';
import 'package:admin_web/features/accommodation/presentation/application_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';

import 'fake_accommodation_repository.dart';

Widget _host(FakeAccommodationRepository fake) => ProviderScope(
      overrides: [accommodationRepositoryProvider.overrideWithValue(fake)],
      child: const MaterialApp(
        home: ApplicationDetailScreen(applicationId: 'app-1'),
      ),
    );

void main() {
  testWidgets('shows error state on load failure', (tester) async {
    final fake = FakeAccommodationRepository()..detailShouldFail = true;
    await tester.pumpWidget(_host(fake));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Server error'), findsOneWidget);
  });

  testWidgets(
      'renders room type, tenancy dates, and a fee ledger with status badge',
      (tester) async {
    final fake = FakeAccommodationRepository()
      ..applicationDetail = AccommodationApplication(
        id: 'app-1',
        studentId: 's1',
        studentName: 'Ali bin Ahmad',
        roomType: 'single',
        status: 'submitted',
        tenancyStart: DateTime.utc(2026, 3, 1),
        tenancyEnd: DateTime.utc(2026, 6, 30),
        createdAt: DateTime.utc(2026, 7, 5),
        updatedAt: DateTime.utc(2026, 7, 5),
      )
      ..applicationFees = [
        Fee(
          id: 'fee-1',
          applicationId: 'app-1',
          studentId: 's1',
          kind: 'deposit',
          amount: 680,
          currency: 'MYR',
          status: 'paid',
          createdAt: DateTime.utc(2026, 7, 5),
        ),
      ];
    await tester.pumpWidget(_host(fake));
    await tester.pumpAndSettle();
    expect(find.text('Ali bin Ahmad'), findsOneWidget);
    // Room type uses RoomPricing.label ('single' -> 'Single Room').
    expect(find.text('Single Room'), findsOneWidget);
    // Fee ledger row + paid badge (KizStatusTab upper-cases labels).
    expect(find.text('Fees'), findsOneWidget);
    expect(find.text('Deposit'), findsOneWidget);
    expect(find.text('PAID'), findsOneWidget);
    // submitted → Approve/Reject actions visible
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Reject'), findsOneWidget);
  });

  testWidgets('hides Approve/Reject for non-submitted status', (tester) async {
    final fake = FakeAccommodationRepository()
      ..applicationDetail = AccommodationApplication(
        id: 'app-1',
        studentId: 's1',
        studentName: 'Siti',
        roomType: 'twin_sharing',
        status: 'approved',
        assignedBlockName: 'Block A',
        assignedRoomNumber: '101',
        assignedBedLabel: 'A',
        createdAt: DateTime.utc(2026, 7, 5),
        updatedAt: DateTime.utc(2026, 7, 5),
      );
    await tester.pumpWidget(_host(fake));
    await tester.pumpAndSettle();
    expect(find.text('Approve'), findsNothing);
    expect(find.textContaining('Block A'), findsOneWidget);
    expect(find.text('Bed'), findsNothing);
  });
}
