import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/features/auth/data/session_store.dart';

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
  final user = User(
    id: 'u1', identifier: 'A123456', name: 'Sara', role: 'student',
    createdAt: DateTime.utc(2026, 1, 1),
  );

  test('save then read round-trips token and user', () async {
    final store = SessionStore(storage: _FakeStore());
    await store.save(token: 'tok', user: user);
    final s = await store.read();
    expect(s, isNotNull);
    expect(s!.token, 'tok');
    expect(s.user.identifier, 'A123456');
  });

  test('read returns null when empty', () async {
    expect(await SessionStore(storage: _FakeStore()).read(), isNull);
  });

  test('clear removes the session', () async {
    final store = SessionStore(storage: _FakeStore());
    await store.save(token: 'tok', user: user);
    await store.clear();
    expect(await store.read(), isNull);
  });
}
