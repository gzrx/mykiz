import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/accommodation/application/accommodation_provider.dart';
import 'package:student_app/features/accommodation/presentation/accommodation_screen.dart';

void main() {
  testWidgets('closed window shows explicit closed state', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        accommodationWindowProvider.overrideWith((ref) async => false),
        myAccommodationAppsProvider.overrideWith(
          (ref) async =>
              const MyApplicationsResponse(active: [], history: []),
        ),
        myFeesProvider.overrideWith((ref) async => []),
      ],
      child: const MaterialApp(home: AccommodationScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Applications are closed'), findsOneWidget);
    // The apply form must not be shown.
    expect(find.text('Pay deposit & submit'), findsNothing);
  });
}
