import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/accommodation/application/accommodation_provider.dart';
import 'package:student_app/features/accommodation/presentation/accommodation_screen.dart';
import 'package:student_app/features/accommodation/presentation/room_detail_screen.dart';

void main() {
  Widget buildApp() => ProviderScope(
        overrides: [
          accommodationWindowProvider.overrideWith((ref) async => true),
          myAccommodationAppsProvider.overrideWith(
            (ref) async =>
                const MyApplicationsResponse(active: [], history: []),
          ),
          myFeesProvider.overrideWith((ref) async => []),
        ],
        child: const MaterialApp(home: AccommodationScreen()),
      );

  // Full-bleed photo cards are tall (16:10 aspect ratio at full width), so
  // two of them plus the Fees section exceed the default 800x600 test
  // surface. Widen the surface so ListView's sliver virtualization builds
  // the whole scroll content instead of only what fits the default
  // viewport + cache extent.
  Future<void> pumpTall(WidgetTester tester, Widget app) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
  }

  testWidgets('catalog shows a card per room type with price', (tester) async {
    await pumpTall(tester, buildApp());

    expect(find.text('Our Rooms'), findsOneWidget);
    expect(find.text('Single Room'), findsWidgets);
    expect(find.text('Double Room'), findsWidgets);
    expect(find.textContaining('RM680'), findsOneWidget);
    expect(find.textContaining('RM490'), findsOneWidget);
    // Inline apply form no longer on the main screen.
    expect(find.text('Pay deposit & submit'), findsNothing);
  });

  testWidgets('tapping a room card opens the detail screen', (tester) async {
    await pumpTall(tester, buildApp());

    await tester.tap(find.text('Single Room').first);
    await tester.pumpAndSettle();

    expect(find.byType(RoomDetailScreen), findsOneWidget);
  });
}
