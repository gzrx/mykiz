import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/features/auth/application/auth_provider.dart';
import 'package:student_app/features/auth/data/session_store.dart';

/// In-memory secure-storage substitute.
class _FakeStore implements SessionKeyValueStore {
  final Map<String, String> _m = {};
  @override
  Future<void> write(String k, String v) async => _m[k] = v;
  @override
  Future<String?> read(String k) async => _m[k];
  @override
  Future<void> delete(String k) async => _m.remove(k);
}

/// Fake client that mirrors the real [MyKizApiClient] 401 behaviour: on a
/// credential failure it invokes the injected [onUnauthorized] synchronously
/// (as the real client does before the exception propagates), then throws
/// [UnauthorizedException]. The wired [onUnauthorized] is the *production*
/// [handleUnauthorized], so this test exercises the real gate.
class _FakeApiClient extends Fake implements MyKizApiClient {
  _FakeApiClient(this.onUnauthorized);
  final void Function() onUnauthorized;

  @override
  Future<LoginResponse> login({
    required String identifier,
    required String password,
  }) async {
    onUnauthorized();
    throw const UnauthorizedException(
      code: 'INVALID_CREDENTIALS',
      message: 'The provided ID or password is incorrect',
    );
  }

  @override
  void setToken(String token) {}
  @override
  void clearToken() {}

  /// Lets the mid-session-expiry test fire the same 401 hook.
  void fireUnauthorized() => onUnauthorized();
}

String _fakeJwt(int exp) {
  return _seg({'alg': 'HS256'}) + '.' + _seg({'exp': exp}) + '.sig';
}

String _seg(Map<String, dynamic> m) {
  return base64Url.encode(utf8.encode(json.encode(m))).replaceAll('=', '');
}

void main() {
  final user = User(
    id: 'u1', identifier: 'A123456', name: 'Sara', role: 'student',
    createdAt: DateTime.utc(2026, 1, 1),
  );

  test(
      'failed login (credential 401) preserves error message — gated '
      'onUnauthorized does not clobber it', () async {
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider
            .overrideWithValue(SessionStore(storage: _FakeStore())),
        apiClientProvider.overrideWith(
          (ref) => _FakeApiClient(() => handleUnauthorized(ref)),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.notifier).login(
          identifier: 'A123456',
          password: 'wrong-password',
        );
    // Flush any pending logout() async continuation — the pre-fix clobber path
    // (logout() suspends at `await _sessionStore.clear()` then resets state
    // without an errorMessage). With the gate, logout() is never invoked here.
    await Future<void>.delayed(Duration.zero);

    final state = container.read(authProvider);
    expect(state.status, AuthStatus.unauthenticated);
    expect(state.errorMessage, 'The provided ID or password is incorrect');
    expect(state.token, isNull);
  });

  test('mid-session 401 while authenticated still logs out', () async {
    // Seed a valid, unexpired persisted session so resolveInitial() authenticates.
    final store = SessionStore(storage: _FakeStore());
    final validJwt = _fakeJwt(
      DateTime.now().add(const Duration(hours: 5)).millisecondsSinceEpoch ~/
          1000,
    );
    await store.save(token: validJwt, user: user);

    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        apiClientProvider.overrideWith(
          (ref) => _FakeApiClient(() => handleUnauthorized(ref)),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.notifier).resolveInitial();
    expect(container.read(authProvider).status, AuthStatus.authenticated);

    // A genuine mid-session 401 must still log the user out.
    (container.read(apiClientProvider) as _FakeApiClient).fireUnauthorized();
    await Future<void>.delayed(Duration.zero);

    expect(container.read(authProvider).status, AuthStatus.unauthenticated);
    expect(await store.read(), isNull); // session cleared
  });
}
