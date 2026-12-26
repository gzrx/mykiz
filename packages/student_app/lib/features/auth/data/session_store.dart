import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_core/shared_core.dart';

/// Minimal key/value seam so tests can substitute an in-memory store.
abstract class SessionKeyValueStore {
  Future<void> write(String key, String value);
  Future<String?> read(String key);
  Future<void> delete(String key);
}

class _SecureStore implements SessionKeyValueStore {
  const _SecureStore();
  static const _s = FlutterSecureStorage();
  @override
  Future<void> write(String key, String value) => _s.write(key: key, value: value);
  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> delete(String key) => _s.delete(key: key);
}

class StoredSession {
  const StoredSession({required this.token, required this.user});
  final String token;
  final User user;
}

/// Persists the student session (JWT + user) in the OS secure keystore.
class SessionStore {
  SessionStore({SessionKeyValueStore? storage})
      : _storage = storage ?? const _SecureStore();

  final SessionKeyValueStore _storage;
  static const _tokenKey = 'mykiz.session.token';
  static const _userKey = 'mykiz.session.user';

  Future<void> save({required String token, required User user}) async {
    await _storage.write(_tokenKey, token);
    await _storage.write(_userKey, json.encode(user.toJson()));
  }

  Future<StoredSession?> read() async {
    final token = await _storage.read(_tokenKey);
    final userJson = await _storage.read(_userKey);
    if (token == null || userJson == null) return null;
    try {
      final user = User.fromJson(json.decode(userJson) as Map<String, dynamic>);
      return StoredSession(token: token, user: user);
    } catch (_) {
      return null; // corrupt payload → treat as no session
    }
  }

  Future<void> clear() async {
    await _storage.delete(_tokenKey);
    await _storage.delete(_userKey);
  }
}
