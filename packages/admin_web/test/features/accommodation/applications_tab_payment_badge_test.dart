// Task 8: the applications table shows a per-row payment badge derived from
// the application status. `pending_payment` rows are shown clearly labelled
// ("Awaiting payment") rather than hidden, so admins can see the funnel.

import 'package:admin_web/features/accommodation/data/accommodation_repository.dart';
import 'package:admin_web/features/accommodation/presentation/applications_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';

import 'fake_accommodation_repository.dart';

AccommodationApplication _app(String id, String status) =>
    AccommodationApplication(
      id: id,
      studentId: 's-$id',
      studentName: 'Student $id',
      roomType: 'single',
      status: status,
      createdAt: DateTime.utc(2026, 7, 5),
      updatedAt: DateTime.utc(2026, 7, 5),
    );

Widget _host(FakeAccommodationRepository fake) => ProviderScope(
      overrides: [accommodationRepositoryProvider.overrideWithValue(fake)],
      child: const MaterialApp(home: Scaffold(body: ApplicationsTab())),
    );

void main() {
  testWidgets('derives a payment badge per row from status', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final fake = FakeAccommodationRepository()
      ..applications = [
        _app('1', 'pending_payment'),
        _app('2', 'submitted'),
        _app('3', 'rejected'),
      ];
    await tester.pumpWidget(_host(fake));
    await tester.pumpAndSettle();

    // KizStatusTab upper-cases labels. The rejected row shows no payment
    // badge: the list view has only application status, so it cannot
    // confirm whether the Stripe refund actually succeeded (a reject whose
    // refund failed leaves the deposit fee `paid`).
    expect(find.text('AWAITING PAYMENT'), findsOneWidget);
    expect(find.text('PAID'), findsOneWidget);
    expect(find.text('REFUNDED'), findsNothing);
  });

  test('paymentBadge maps status to (kind, label), or null when unknown', () {
    expect(paymentBadge('pending_payment')?.$2, 'Awaiting payment');
    expect(paymentBadge('submitted')?.$2, 'Paid');
    expect(paymentBadge('approved')?.$2, 'Paid');
    expect(paymentBadge('rejected'), isNull);
  });
}
