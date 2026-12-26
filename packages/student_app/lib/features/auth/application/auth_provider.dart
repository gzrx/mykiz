import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../data/jwt_utils.dart';
import '../data/session_store.dart';

/// Authentication state for the student app.
enum AuthStatus {
  /// Initial bootstrap state before the app has resolved whether a session
  /// exists. Used to gate the router so no protected route can flash before
  /// the redirect settles.
  unknown,

  /// User is authenticated with a valid token.
  authenticated,

  /// User is not authenticated.
  unauthenticated,

  /// Authentication is in progress (e.g. login request).
  loading,
}

/// Holds the current authentication state including token and user.
class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.token,
    this.user,
    this.errorMessage,
  });

  final AuthStatus status;
  final String? token;
  final User? user;
  final String? errorMessage;

  AuthState copyWith({
    AuthStatus? status,
    String? token,
    User? user,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      token: token ?? this.token,
      user: user ?? this.user,
      errorMessage: errorMessage,
    );
  }
}

/// Handles a 401 surfaced by the API client.
///
/// Only logs out when an authenticated session actually exists. A failed
/// login/register runs while status is `loading`/`unauthenticated`, and the
/// backend returns 401 for bad credentials too — calling [AuthNotifier.logout]
/// there would clobber the error message the login/register catch block just
/// set (logout()'s async continuation resets state with no `errorMessage`). A
/// genuine mid-session expiry runs while `authenticated`, so it still logs out.
/// Cold start clears storage directly and never reaches this path.
void handleUnauthorized(Ref ref) {
  // Read only the notifier (never `ref.read(authProvider)` — reading the
  // provider's value from apiClientProvider's ref would form a Riverpod
  // dependency cycle, since authProvider watches apiClientProvider).
  final auth = ref.read(authProvider.notifier);
  if (auth.currentStatus == AuthStatus.authenticated) {
    auth.logout();
  }
}

/// Provider for the API client instance.
final Provider<MyKizApiClient> apiClientProvider = Provider<MyKizApiClient>((ref) {
  return MyKizApiClient(
    baseUrl: const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://api.isaacfurqan.dev',
    ),
    onUnauthorized: () => handleUnauthorized(ref),
  );
});

/// Provider for the persisted-session store.
final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore());

/// Pure bootstrap decision: given a persisted session (or null), decide the
/// initial auth state. Extracted so it is unit-testable without secure storage.
class BootstrapDecision {
  const BootstrapDecision(this.status, {this.token, this.user});
  final AuthStatus status;
  final String? token;
  final User? user;
}

BootstrapDecision resolveBootstrap(StoredSession? session, {DateTime? now}) {
  if (session == null) return const BootstrapDecision(AuthStatus.unauthenticated);
  if (isJwtExpired(session.token, now: now)) {
    return const BootstrapDecision(AuthStatus.unauthenticated);
  }
  return BootstrapDecision(
    AuthStatus.authenticated,
    token: session.token,
    user: session.user,
  );
}

/// Notifier that manages authentication state.
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._apiClient, this._sessionStore) : super(const AuthState());

  final MyKizApiClient _apiClient;
  final SessionStore _sessionStore;

  /// Current auth status, exposed so the API client's 401 handler can gate
  /// logout without reading `authProvider`'s value (which would cycle).
  AuthStatus get currentStatus => state.status;

  /// Attempts to log in with the given matric number and password.
  Future<void> login({
    required String identifier,
    required String password,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);

    try {
      final response = await _apiClient.login(
        identifier: identifier,
        password: password,
      );

      // Store token in the API client for subsequent requests.
      _apiClient.setToken(response.token);
      await _sessionStore.save(token: response.token, user: response.user);

      state = AuthState(
        status: AuthStatus.authenticated,
        token: response.token,
        user: response.user,
      );
    } on ApiException catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: e.message,
      );
    } catch (e) {
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'An unexpected error occurred. Please try again.',
      );
    }
  }

  /// Registers a new student account and logs in on success.
  Future<void> register({
    required String identifier,
    required String name,
    required String email,
    required String password,
    ProfilePhotoUpload? photo,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);

    try {
      final response = await _apiClient.register(
        identifier: identifier,
        name: name,
        email: email,
        password: password,
        photo: photo,
      );

      _apiClient.setToken(response.token);
      await _sessionStore.save(token: response.token, user: response.user);

      state = AuthState(
        status: AuthStatus.authenticated,
        token: response.token,
        user: response.user,
      );
    } on ApiException catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: e.message,
      );
    } catch (e) {
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: 'An unexpected error occurred. Please try again.',
      );
    }
  }

  /// Logs out the current user.
  Future<void> logout() async {
    _apiClient.clearToken();
    await _sessionStore.clear();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Restores a persisted session on cold start. Valid + unexpired → authed;
  /// otherwise unauthenticated (and any stale token is cleared).
  Future<void> resolveInitial() async {
    if (state.status != AuthStatus.unknown) return;
    final session = await _sessionStore.read();
    final decision = resolveBootstrap(session);
    if (decision.status == AuthStatus.authenticated) {
      _apiClient.setToken(decision.token!);
      state = AuthState(
        status: AuthStatus.authenticated,
        token: decision.token,
        user: decision.user,
      );
    } else {
      await _sessionStore.clear();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }
}

/// Provider for the auth state notifier.
final StateNotifierProvider<AuthNotifier, AuthState> authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final sessionStore = ref.watch(sessionStoreProvider);
  return AuthNotifier(apiClient, sessionStore);
});
