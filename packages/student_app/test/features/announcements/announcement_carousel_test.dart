import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/announcements/presentation/announcement_carousel.dart';

/// A valid, decodable 1x1 PNG so [Image.memory] doesn't throw on paint.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
  '+M8AAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
);

void main() {
  testWidgets('renders a PageView and one dot per image', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnouncementCarousel(
            imageKeys: const ['a.jpg', 'b.jpg', 'c.jpg'],
            loadBytes: (_) async => _png,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(PageView), findsOneWidget);
    expect(find.byKey(const ValueKey('carousel-dots')), findsOneWidget);
    expect(find.byKey(const ValueKey('dot-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('dot-2')), findsOneWidget);
  });

  testWidgets('single image hides the dot indicator', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnouncementCarousel(
            imageKeys: const ['a.jpg'],
            loadBytes: (_) async => _png,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('carousel-dots')), findsNothing);
  });

  testWidgets('empty keys render nothing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnouncementCarousel(
            imageKeys: const [],
            loadBytes: (_) async => _png,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(PageView), findsNothing);
  });
}
