import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/accommodation/application/accommodation_provider.dart';
import 'package:student_app/features/accommodation/presentation/room_detail_screen.dart';

void main() {
  Widget buildApp(String roomType) => ProviderScope(
        overrides: [
          myAccommodationAppsProvider.overrideWith(
            (ref) async =>
                const MyApplicationsResponse(active: [], history: []),
          ),
          myFeesProvider.overrideWith((ref) async => []),
        ],
        child: MaterialApp(home: RoomDetailScreen(roomType: roomType)),
      );

  testWidgets('detail screen shows the deposit banner and submit CTA',
      (tester) async {
    await tester.pumpWidget(buildApp('single'));
    await tester.pump();

    expect(find.textContaining('RM680'), findsWidgets);
    expect(find.text('Select start date (today or later)'), findsOneWidget);
    expect(find.text('Select end date (after start date)'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Pay deposit & submit'),
        findsOneWidget);
  });

  testWidgets('submit is disabled until both dates are chosen',
      (tester) async {
    // The apply section now sits below a full-bleed gallery + content on
    // this screen (unlike the old accommodation_screen.dart form, which was
    // near the top), so the default 800x600 test surface isn't tall enough
    // to bring the date tiles into a tappable position. Widen the surface
    // instead of scrolling.
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(buildApp('single'));
    await tester.pump();

    ElevatedButton submitButton() => tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Pay deposit & submit'),
        );

    // Room type is fixed by the screen; only dates gate the CTA.
    expect(submitButton().onPressed, isNull);

    await tester.tap(find.text('Select start date (today or later)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(submitButton().onPressed, isNull);

    await tester.tap(find.text('Select end date (after start date)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(submitButton().onPressed, isNotNull);
  });
}
