import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/features/auth/data/session_store.dart';

// Reuse the pure bootstrap decision extracted in Step 3.
import 'package:student_app/features/auth/application/auth_provider.dart';

void main() {
  final user = User(
    id: 'u1', identifier: 'A1', name: 'S', role: 'student',
    createdAt: DateTime.utc(2026, 1, 1),
  );

  test('valid stored session with unexpired token → authenticated', () {
    final now = DateTime.utc(2026, 1, 1, 12);
    final future = now.add(const Duration(hours: 5)).millisecondsSinceEpoch ~/ 1000;
    final token = _fakeJwt(future);
    final decision = resolveBootstrap(
      StoredSession(token: token, user: user),
      now: now,
    );
    expect(decision.status, AuthStatus.authenticated);
    expect(decision.token, token);
  });

  test('expired token → unauthenticated', () {
    final now = DateTime.utc(2026, 1, 1, 12);
    final past = now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
    final decision = resolveBootstrap(
      StoredSession(token: _fakeJwt(past), user: user),
      now: now,
    );
    expect(decision.status, AuthStatus.unauthenticated);
  });

  test('no stored session → unauthenticated', () {
    expect(resolveBootstrap(null).status, AuthStatus.unauthenticated);
  });
}

String _fakeJwt(int exp) {
  // identical helper to jwt_utils_test
  return _seg({'alg': 'HS256'}) + '.' + _seg({'exp': exp}) + '.sig';
}
String _seg(Map<String, dynamic> m) {
  // base64Url without padding (copied from jwt_utils_test.dart)
  return base64Url.encode(utf8.encode(json.encode(m))).replaceAll('=', '');
}
