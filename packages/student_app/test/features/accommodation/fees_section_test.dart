import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/features/accommodation/application/fees_provider.dart';
import 'package:student_app/features/accommodation/presentation/fees_section.dart';

Fee _fee({
  required String id,
  required String kind,
  required String status,
  DateTime? periodMonth,
  double amount = 680.0,
  DateTime? paidAt,
}) =>
    Fee(
      id: id,
      applicationId: 'app-1',
      studentId: 'student-1',
      kind: kind,
      periodMonth: periodMonth,
      amount: amount,
      currency: 'myr',
      status: status,
      paidAt: paidAt,
      createdAt: DateTime.utc(2026, 1, 1),
    );

void main() {
  testWidgets('shows unpaid fees under Due now with a Pay button',
      (tester) async {
    final fees = [
      _fee(id: 'f1', kind: 'deposit', status: 'unpaid'),
    ];

    await tester.pumpWidget(ProviderScope(
      overrides: [
        myFeesProvider.overrideWith((ref) async => fees),
      ],
      child: const MaterialApp(home: Scaffold(body: FeesSection())),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Due now'), findsOneWidget);
    expect(find.text('Deposit'), findsOneWidget);
    expect(find.text('RM680.00'), findsOneWidget);
    expect(find.text('Pay RM680'), findsOneWidget);
    expect(find.text('Payment history'), findsNothing);
  });

  testWidgets('shows paid/refunded fees under Payment history', (
    tester,
  ) async {
    final fees = [
      _fee(
        id: 'f1',
        kind: 'deposit',
        status: 'paid',
        paidAt: DateTime.utc(2026, 2, 1),
      ),
      _fee(
        id: 'f2',
        kind: 'monthly_rent',
        status: 'paid',
        periodMonth: DateTime.utc(2026, 3, 1),
        amount: 490.0,
        paidAt: DateTime.utc(2026, 3, 1),
      ),
    ];

    await tester.pumpWidget(ProviderScope(
      overrides: [
        myFeesProvider.overrideWith((ref) async => fees),
      ],
      child: const MaterialApp(home: Scaffold(body: FeesSection())),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Payment history'), findsOneWidget);
    expect(find.text('Deposit'), findsOneWidget);
    expect(find.text('Rent Mar 2026'), findsOneWidget);
    expect(find.text('Due now'), findsNothing);
    // KizStatusTab renders labels upper-cased.
    expect(find.text('PAID'), findsNWidgets(2));
  });
}
