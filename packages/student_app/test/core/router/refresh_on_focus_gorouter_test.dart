import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/core/router/app_router.dart';
import 'package:student_app/features/announcements/presentation/announcement_detail_screen.dart';
import 'package:student_app/features/announcements/presentation/announcements_list_screen.dart';
import 'package:student_app/features/auth/application/auth_provider.dart';
import 'package:student_app/features/auth/data/session_store.dart';

class MockMyKizApiClient extends Mock implements MyKizApiClient {}

/// Validates the Task 8 open item through the REAL go_router stack (not a
/// plain Navigator): does popping a detail route pushed via `context.push`
/// fire `didPopNext` on the list route beneath it, given these routes are
/// nested `GoRoute`s with no `ShellRoute` (i.e. one Navigator for the whole
/// app)?
void main() {
  late MockMyKizApiClient mockApiClient;

  setUp(() {
    mockApiClient = MockMyKizApiClient();
    when(() => mockApiClient.listAnnouncements(
          page: any(named: 'page'),
          limit: any(named: 'limit'),
        )).thenAnswer((_) async => const PaginatedResponse(
          items: <Announcement>[],
          meta: PaginationMeta(
            currentPage: 1,
            limit: 20,
            totalItems: 0,
            totalPages: 1,
          ),
        ));
    when(() => mockApiClient.getAnnouncement(any())).thenAnswer(
      (i) async => Announcement(
        id: i.positionalArguments.first as String,
        title: 'T',
        body: 'B',
        authorId: 'a',
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      ),
    );
  });

  testWidgets(
    'popping a pushed detail route re-fetches the underlying list route '
    'via didPopNext through the real GoRouter/Navigator stack',
    (tester) async {
      final container = ProviderContainer(overrides: [
        authProvider.overrideWith(
          (_) => _FakeAuthNotifier(_authenticatedState()),
        ),
        apiClientProvider.overrideWithValue(mockApiClient),
      ]);
      addTearDown(container.dispose);

      final router = container.read(appRouterProvider);
      router.go('/announcements');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Initial load from the list screen's initState.
      verify(() => mockApiClient.listAnnouncements(
            page: any(named: 'page'),
            limit: any(named: 'limit'),
          )).called(1);
      expect(find.byType(AnnouncementsListScreen), findsOneWidget);

      // Push the detail route the same way a real tap would
      // (context.push onto the SAME root navigator - no ShellRoute here).
      router.push('/announcements/abc-123');
      await tester.pumpAndSettle();
      expect(find.byType(AnnouncementDetailScreen), findsOneWidget);

      // Pop back to the list route.
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(AnnouncementsListScreen), findsOneWidget);

      // If didPopNext fired through go_router's Navigator, the list screen's
      // onFocusRefresh ran loadAnnouncements() a SECOND time.
      verify(() => mockApiClient.listAnnouncements(
            page: any(named: 'page'),
            limit: any(named: 'limit'),
          )).called(1);
    },
  );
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
      : super(MockMyKizApiClient(), SessionStore(storage: _FakeStore()));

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
