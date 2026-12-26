import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:api_client/api_client.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/features/announcements/application/announcements_provider.dart';
import 'package:student_app/features/announcements/data/announcements_repository.dart';
import 'package:student_app/features/announcements/presentation/announcement_hero_card.dart';
import 'package:student_app/features/announcements/presentation/announcement_quick_view.dart';
import 'package:student_app/features/auth/application/auth_provider.dart';

final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
  '+M8AAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
);

class _FakeRepo extends Fake implements AnnouncementsRepository {}

class _FakeClient extends Fake implements MyKizApiClient {
  @override
  Future<Uint8List> getImage(String key) async => _png;
}

/// Fake notifier that emits a fixed state and never hits the network.
class _FakeAnnNotifier extends AnnouncementsListNotifier {
  _FakeAnnNotifier(this._fixed) : super(_FakeRepo());
  final AnnouncementsListState _fixed;
  @override
  AnnouncementsListState get state => _fixed;
  @override
  Future<void> loadAnnouncements() async {}
}

List<Announcement> _anns(int n) => [
      for (var i = 0; i < n; i++)
        Announcement(
          id: 'a$i',
          title: 'Notice $i',
          body: 'body $i',
          authorId: 'admin',
          createdAt: DateTime(2026, 7, 4),
          updatedAt: DateTime(2026, 7, 4),
        ),
    ];

Widget _host(AnnouncementsListState state) {
  final router = GoRouter(
    initialLocation: '/dashboard',
    routes: [
      GoRoute(
        path: '/dashboard',
        builder: (_, __) => const Scaffold(body: AnnouncementQuickView()),
      ),
      GoRoute(
        path: '/announcements',
        builder: (_, __) => const Scaffold(body: Text('List Page')),
      ),
      GoRoute(
        path: '/announcements/:id',
        builder: (_, s) =>
            Scaffold(body: Text('Detail ${s.pathParameters['id']}')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      announcementsListProvider.overrideWith((_) => _FakeAnnNotifier(state)),
      apiClientProvider.overrideWithValue(_FakeClient()),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('empty state: header + See all present, no PageView',
      (tester) async {
    await tester.pumpWidget(_host(const AnnouncementsListState()));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('qv-see-all')), findsOneWidget);
    expect(find.byKey(const ValueKey('qv-pageview')), findsNothing);
  });

  testWidgets('error state: header + See all present, no PageView',
      (tester) async {
    await tester.pumpWidget(
        _host(const AnnouncementsListState(error: 'boom')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('qv-see-all')), findsOneWidget);
    expect(find.byKey(const ValueKey('qv-pageview')), findsNothing);
  });

  testWidgets('data state: PageView with min(items,5) cards and dots',
      (tester) async {
    await tester
        .pumpWidget(_host(AnnouncementsListState(announcements: _anns(7))));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('qv-pageview')), findsOneWidget);
    expect(find.byKey(const ValueKey('qv-dots')), findsOneWidget);
    // Only the first card is laid out by PageView at rest.
    expect(find.byType(AnnouncementHeroCard), findsWidgets);
  });

  testWidgets('tapping See all pushes /announcements', (tester) async {
    await tester
        .pumpWidget(_host(AnnouncementsListState(announcements: _anns(3))));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('qv-see-all')));
    await tester.pumpAndSettle();

    expect(find.text('List Page'), findsOneWidget);
  });

  testWidgets('auto-scrolls to next page after 5s and wraps around',
      (tester) async {
    await tester
        .pumpWidget(_host(AnnouncementsListState(announcements: _anns(3))));
    await tester.pumpAndSettle();

    final pageView = tester.widget<PageView>(
      find.byKey(const ValueKey('qv-pageview')),
    );
    expect(pageView.controller!.page?.round(), 0);

    // First interval → page 1.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(pageView.controller!.page?.round(), 1);

    // Two more intervals: 1 → 2 → wrap to 0.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(pageView.controller!.page?.round(), 0);
  });
}
