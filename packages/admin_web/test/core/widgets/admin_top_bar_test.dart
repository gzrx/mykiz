import 'package:admin_web/core/widgets/admin_top_bar.dart';
import 'package:admin_web/features/auth/application/auth_provider.dart';
import 'package:admin_web/features/auth/data/auth_repository.dart';
import 'package:admin_web/features/auth/data/auth_storage.dart';
import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';

class _FakeAuthStorage extends AuthStorage {
  @override
  Future<void> save(String token, User user) async {}
  @override
  Future<({String token, User user})?> read() async => null;
  @override
  Future<void> clear() async {}
}

void main() {
  final testUser = User(
    id: 'user-1',
    identifier: 'S12345',
    name: 'Jane Doe',
    role: 'admin',
    createdAt: DateTime(2024, 1, 1),
  );

  Widget buildTestable(AuthNotifier Function(Ref) createNotifier) {
    return ProviderScope(
      overrides: [
        authProvider.overrideWith(createNotifier),
      ],
      child: const MaterialApp(
        home: Scaffold(body: AdminTopBar()),
      ),
    );
  }

  AuthNotifier authenticatedNotifier(Ref ref) {
    final apiClient = MyKizApiClient(baseUrl: 'http://test');
    final notifier = AuthNotifier(
      AuthRepository(apiClient),
      apiClient,
      _FakeAuthStorage(),
    );
    notifier.state = AuthState(
      status: AuthStatus.authenticated,
      token: 'tok',
      user: testUser,
    );
    return notifier;
  }

  testWidgets('shows MyKIZ wordmark and avatar initials', (tester) async {
    await tester.pumpWidget(buildTestable(authenticatedNotifier));
    expect(find.text('MyKIZ'), findsOneWidget);
    expect(find.text('JD'), findsOneWidget);
  });

  testWidgets('tapping avatar opens popup with name, role, identifier',
      (tester) async {
    await tester.pumpWidget(buildTestable(authenticatedNotifier));
    await tester.tap(find.text('JD'));
    await tester.pumpAndSettle();

    expect(find.text('Jane Doe'), findsOneWidget);
    expect(find.text('admin'), findsOneWidget);
    expect(find.text('S12345'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
  });

  testWidgets('selecting Log out calls authProvider.notifier.logout()',
      (tester) async {
    var logoutCalled = false;

    AuthNotifier spyNotifier(Ref ref) {
      final apiClient = MyKizApiClient(baseUrl: 'http://test');
      final notifier = _SpyAuthNotifier(
        AuthRepository(apiClient),
        apiClient,
        _FakeAuthStorage(),
        onLogout: () => logoutCalled = true,
      );
      notifier.state = AuthState(
        status: AuthStatus.authenticated,
        token: 'tok',
        user: testUser,
      );
      return notifier;
    }

    await tester.pumpWidget(buildTestable(spyNotifier));
    await tester.tap(find.text('JD'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(logoutCalled, isTrue);
  });

  testWidgets('renders fallback initial when user is null', (tester) async {
    AuthNotifier unauthenticatedNotifier(Ref ref) {
      final apiClient = MyKizApiClient(baseUrl: 'http://test');
      final notifier = AuthNotifier(
        AuthRepository(apiClient),
        apiClient,
        _FakeAuthStorage(),
      );
      notifier.state = const AuthState(status: AuthStatus.unauthenticated);
      return notifier;
    }

    await tester.pumpWidget(buildTestable(unauthenticatedNotifier));
    await tester.pumpAndSettle();

    expect(find.text('S'), findsOneWidget);
  });
}

class _SpyAuthNotifier extends AuthNotifier {
  _SpyAuthNotifier(super.repository, super.apiClient, super.storage,
      {required this.onLogout});

  final VoidCallback onLogout;

  @override
  Future<void> logout() async {
    onLogout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}
