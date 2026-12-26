import 'package:admin_web/features/accommodation/data/accommodation_repository.dart';
import 'package:admin_web/features/accommodation/presentation/check_in_out_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';

import 'fake_accommodation_repository.dart';

AccommodationApplication _app(String id, String name) => AccommodationApplication(
      id: id,
      studentId: 's-$id',
      roomType: 'single',
      status: 'approved',
      studentName: name,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

/// Returns whatever `approved` currently holds, so a test can mutate the
/// backing list between fetches to simulate server-side changes.
class _Repo extends FakeAccommodationRepository {
  List<AccommodationApplication> approved;
  _Repo(this.approved);

  @override
  Future<({List<AccommodationApplication> items, int total})> listApplications({
    String? status,
    int page = 1,
    int limit = 20,
  }) async {
    if (status == 'approved') return (items: approved, total: approved.length);
    return (items: const <AccommodationApplication>[], total: 0);
  }
}

void main() {
  testWidgets('refetches the awaiting list when the app regains focus',
      (tester) async {
    final repo = _Repo([_app('a1', 'Ali')]);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        accommodationRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaterialApp(home: Scaffold(body: CheckInOutTab())),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Ali'), findsOneWidget);

    // Server state changes (e.g. an application was just approved elsewhere).
    repo.approved = [_app('a2', 'Bala')];

    // App returns to the foreground — the tab must refetch, like sibling tabs.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Bala'), findsOneWidget);
    expect(find.text('Ali'), findsNothing);
  });
}
