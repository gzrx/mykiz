import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/features/auth/application/auth_provider.dart';
import 'package:student_app/features/auth/data/session_store.dart';

class MockMyKizApiClient extends Mock implements MyKizApiClient {}

class _FakeStore implements SessionKeyValueStore {
  final Map<String, String> _m = {};
  @override
  Future<void> write(String k, String v) async => _m[k] = v;
  @override
  Future<String?> read(String k) async => _m[k];
  @override
  Future<void> delete(String k) async => _m.remove(k);
}

void main() {
  late MockMyKizApiClient mockApiClient;
  late AuthNotifier authNotifier;

  setUp(() {
    mockApiClient = MockMyKizApiClient();
    authNotifier =
        AuthNotifier(mockApiClient, SessionStore(storage: _FakeStore()));
  });

  group('AuthNotifier', () {
    test('initial state is unknown (bootstrap, prevents dashboard flash)',
        () {
      expect(authNotifier.state.status, AuthStatus.unknown);
      expect(authNotifier.state.token, isNull);
      expect(authNotifier.state.user, isNull);
      expect(authNotifier.state.errorMessage, isNull);
    });

    test('resolveInitial flips unknown to unauthenticated', () async {
      expect(authNotifier.state.status, AuthStatus.unknown);

      await authNotifier.resolveInitial();

      expect(authNotifier.state.status, AuthStatus.unauthenticated);
    });

    test('resolveInitial is a no-op once state has moved past unknown',
        () async {
      final user = User(
        id: 'user-123',
        identifier: 'A123456',
        name: 'Test Student',
        role: 'student',
        createdAt: DateTime(2024, 1, 1),
      );
      final loginResponse = LoginResponse(token: 'jwt-token', user: user);

      when(() => mockApiClient.login(
            identifier: any(named: 'identifier'),
            password: any(named: 'password'),
          )).thenAnswer((_) async => loginResponse);
      when(() => mockApiClient.setToken(any())).thenReturn(null);

      await authNotifier.login(
        identifier: 'A123456',
        password: 'password123',
      );
      expect(authNotifier.state.status, AuthStatus.authenticated);

      await authNotifier.resolveInitial();

      // Should remain authenticated; resolveInitial must not clobber a
      // state that has already moved past the unknown bootstrap phase.
      expect(authNotifier.state.status, AuthStatus.authenticated);
    });

    test('login sets state to loading then authenticated on success',
        () async {
      final user = User(
        id: 'user-123',
        identifier: 'A123456',
        name: 'Test Student',
        role: 'student',
        createdAt: DateTime(2024, 1, 1),
      );
      final loginResponse = LoginResponse(token: 'jwt-token', user: user);

      when(() => mockApiClient.login(
            identifier: any(named: 'identifier'),
            password: any(named: 'password'),
          )).thenAnswer((_) async => loginResponse);

      when(() => mockApiClient.setToken(any())).thenReturn(null);

      final states = <AuthState>[];
      authNotifier.addListener((state) {
        states.add(state);
      });

      await authNotifier.login(
        identifier: 'A123456',
        password: 'password123',
      );

      // Should have gone through loading → authenticated
      expect(states.any((s) => s.status == AuthStatus.loading), isTrue);
      expect(authNotifier.state.status, AuthStatus.authenticated);
      expect(authNotifier.state.token, 'jwt-token');
      expect(authNotifier.state.user, user);
      expect(authNotifier.state.errorMessage, isNull);

      verify(() => mockApiClient.setToken('jwt-token')).called(1);
    });

    test('login sets error message on invalid credentials', () async {
      when(() => mockApiClient.login(
            identifier: any(named: 'identifier'),
            password: any(named: 'password'),
          )).thenThrow(const UnauthorizedException(
        code: 'INVALID_CREDENTIALS',
        message: 'The provided ID or password is incorrect',
      ));

      await authNotifier.login(
        identifier: 'A123456',
        password: 'wrong-password',
      );

      expect(authNotifier.state.status, AuthStatus.unauthenticated);
      expect(authNotifier.state.errorMessage,
          'The provided ID or password is incorrect');
      expect(authNotifier.state.token, isNull);
      expect(authNotifier.state.user, isNull);
    });

    test('login sets generic error message on unexpected exception', () async {
      when(() => mockApiClient.login(
            identifier: any(named: 'identifier'),
            password: any(named: 'password'),
          )).thenThrow(Exception('network error'));

      await authNotifier.login(
        identifier: 'A123456',
        password: 'password123',
      );

      expect(authNotifier.state.status, AuthStatus.unauthenticated);
      expect(authNotifier.state.errorMessage,
          'An unexpected error occurred. Please try again.');
    });

    test('logout clears state and token', () async {
      // First login
      final user = User(
        id: 'user-123',
        identifier: 'A123456',
        name: 'Test Student',
        role: 'student',
        createdAt: DateTime(2024, 1, 1),
      );
      final loginResponse = LoginResponse(token: 'jwt-token', user: user);

      when(() => mockApiClient.login(
            identifier: any(named: 'identifier'),
            password: any(named: 'password'),
          )).thenAnswer((_) async => loginResponse);
      when(() => mockApiClient.setToken(any())).thenReturn(null);
      when(() => mockApiClient.clearToken()).thenReturn(null);

      await authNotifier.login(
        identifier: 'A123456',
        password: 'password123',
      );
      expect(authNotifier.state.status, AuthStatus.authenticated);

      // Now logout
      await authNotifier.logout();

      expect(authNotifier.state.status, AuthStatus.unauthenticated);
      expect(authNotifier.state.token, isNull);
      expect(authNotifier.state.user, isNull);
      verify(() => mockApiClient.clearToken()).called(1);
    });
  });
}
