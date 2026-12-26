import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/features/announcements/presentation/announcement_hero_card.dart';

final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
  '+M8AAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
);

Announcement _ann({
  String id = 'a1',
  String title = 'Water outage tonight',
  List<String> imageKeys = const [],
}) =>
    Announcement(
      id: id,
      title: title,
      body: 'body',
      authorId: 'admin',
      imageKeys: imageKeys,
      createdAt: DateTime(2026, 7, 4, 9, 30),
      updatedAt: DateTime(2026, 7, 4, 9, 30),
    );

Widget _host(Widget child) {
  final router = GoRouter(
    initialLocation: '/dashboard',
    routes: [
      GoRoute(path: '/dashboard', builder: (_, __) => Scaffold(body: child)),
      GoRoute(
        path: '/announcements/:id',
        builder: (_, s) =>
            Scaffold(body: Text('Detail ${s.pathParameters['id']}')),
      ),
    ],
  );
  return MaterialApp.router(routerConfig: router);
}

void main() {
  testWidgets('renders title and an image when imageKeys present',
      (tester) async {
    await tester.pumpWidget(_host(AnnouncementHeroCard(
      announcement: _ann(imageKeys: const ['k.jpg']),
      loadBytes: (_) async => _png,
    )));
    await tester.pump();

    expect(find.text('Water outage tonight'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('renders gradient fallback (no Image) when no imageKeys',
      (tester) async {
    await tester.pumpWidget(_host(AnnouncementHeroCard(
      announcement: _ann(),
      loadBytes: (_) async => _png,
    )));
    await tester.pump();

    expect(find.text('Water outage tonight'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('tapping card pushes /announcements/:id', (tester) async {
    await tester.pumpWidget(_host(AnnouncementHeroCard(
      announcement: _ann(id: 'zed'),
      loadBytes: (_) async => _png,
    )));
    await tester.pump();

    await tester.tap(find.byType(AnnouncementHeroCard));
    await tester.pumpAndSettle();

    expect(find.text('Detail zed'), findsOneWidget);
  });
}
