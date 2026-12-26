import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/core/router/app_router.dart';
import 'package:student_app/features/announcements/presentation/announcement_detail_screen.dart';
import 'package:student_app/features/announcements/presentation/announcements_list_screen.dart';
import 'package:student_app/features/auth/application/auth_provider.dart';
import 'package:student_app/features/auth/data/session_store.dart';

/// Bug condition exploration test.
///
/// **Validates: Requirements 1.1, 1.2, 2.1, 2.2**
///
/// Bug condition: navigating to `/announcements` renders a placeholder
/// Scaffold(body: Center(child: Text('Announcements'))) instead of
/// AnnouncementsListScreen.
///
/// This test asserts the EXPECTED (correct) behavior. It will FAIL on
/// unfixed code, proving the bug exists.
void main() {
  group('Bug Condition: /announcements route', () {
    testWidgets(
      'navigating to /announcements renders AnnouncementsListScreen',
      (tester) async {
        final container = ProviderContainer(overrides: [
          authProvider.overrideWith(
            (_) => _FakeAuthNotifier(_authenticatedState()),
          ),
        ]);

        final router = container.read(appRouterProvider);
        router.go('/announcements');

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        // Expected behavior: AnnouncementsListScreen is rendered
        expect(find.byType(AnnouncementsListScreen), findsOneWidget);
      },
    );

    testWidgets(
      'navigating to /announcements/:id renders AnnouncementDetailScreen',
      (tester) async {
        final container = ProviderContainer(overrides: [
          authProvider.overrideWith(
            (_) => _FakeAuthNotifier(_authenticatedState()),
          ),
          // Fake client so the detail screen's fetch resolves immediately
          // (no real dio request / pending timeout timer at teardown).
          apiClientProvider.overrideWithValue(_FakeApiClient()),
        ]);

        final router = container.read(appRouterProvider);
        router.go('/announcements/abc-123');

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        // pump (not settle): detail screen kicks off a network fetch that
        // never completes in tests; we only assert the route resolved.
        await tester.pump();

        // Expected behavior: the detail screen renders (no "Page Not Found").
        expect(find.byType(AnnouncementDetailScreen), findsOneWidget);
      },
    );
  });
}

AuthState _authenticatedState() => AuthState(
      status: AuthStatus.authenticated,
      token: 'test-token',
      user: User(
        id: '1',
        identifier: 'test-student',
        name: 'Test User',
        role: 'student',
        createdAt: DateTime(2024, 1, 1),
      ),
    );

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(this._initialState)
      : super(_FakeApiClient(), SessionStore(storage: _FakeStore()));

  final AuthState _initialState;

  @override
  AuthState get state => _initialState;

  @override
  set state(AuthState value) {}
}

class _FakeStore implements SessionKeyValueStore {
  final Map<String, String> _m = {};
  @override
  Future<void> write(String k, String v) async => _m[k] = v;
  @override
  Future<String?> read(String k) async => _m[k];
  @override
  Future<void> delete(String k) async => _m.remove(k);
}

class _FakeApiClient extends Fake implements MyKizApiClient {
  @override
  Future<Announcement> getAnnouncement(String id) async => Announcement(
        id: id,
        title: 'T',
        body: 'B',
        authorId: 'a',
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      );
}
