import 'package:admin_web/features/accommodation/application/application_detail_provider.dart';
import 'package:admin_web/features/accommodation/data/accommodation_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';

import 'fake_accommodation_repository.dart';

void main() {
  late FakeAccommodationRepository fake;

  ProviderContainer makeContainer() {
    final c = ProviderContainer(overrides: [
      accommodationRepositoryProvider.overrideWithValue(fake),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  setUp(() => fake = FakeAccommodationRepository());

  test('fetch loads the application and its fee ledger into state', () async {
    fake.applicationDetail = AccommodationApplication(
      id: 'app-1',
      studentId: 's1',
      roomType: 'single',
      status: 'submitted',
      createdAt: DateTime.utc(2026, 7, 5),
      updatedAt: DateTime.utc(2026, 7, 5),
    );
    fake.applicationFees = [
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
    final c = makeContainer();
    await c.read(applicationDetailProvider('app-1').notifier).fetch();
    final state = c.read(applicationDetailProvider('app-1'));
    expect(state.isLoading, isFalse);
    expect(state.application?.id, 'app-1');
    expect(state.fees, hasLength(1));
    expect(state.fees.first.status, 'paid');
    expect(state.errorMessage, isNull);
  });

  test('fetch surfaces an error message on failure', () async {
    fake.detailShouldFail = true;
    final c = makeContainer();
    await c.read(applicationDetailProvider('bad').notifier).fetch();
    final state = c.read(applicationDetailProvider('bad'));
    expect(state.isLoading, isFalse);
    expect(state.application, isNull);
    expect(state.errorMessage, isNotNull);
  });
}
