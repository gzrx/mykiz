import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/accommodation/presentation/room_detail_screen.dart';

void main() {
  Widget wrap(String roomType) => ProviderScope(
        child: MaterialApp(home: RoomDetailScreen(roomType: roomType)),
      );

  testWidgets('single detail shows price, description, features, amenities',
      (tester) async {
    await tester.pumpWidget(wrap('single'));
    await tester.pump(); // let first frame build (assets stay unresolved in test)

    expect(find.text('Single Room'), findsWidgets);
    // Task 4 added a deposit banner that repeats the rate, so RM680 now
    // appears twice (price header + deposit banner).
    expect(find.textContaining('RM680'), findsWidgets);
    expect(find.textContaining('Fully Furnished'), findsOneWidget);
    expect(find.text('Own Bathroom'), findsWidgets);
    expect(find.byType(PageView), findsOneWidget);
  });
}
