// packages/student_app/test/features/auth/jwt_utils_test.dart
import 'dart:convert';
import 'package:student_app/features/auth/data/jwt_utils.dart';
import 'package:flutter_test/flutter_test.dart';

String _fakeJwt(int expEpochSeconds) {
  String seg(Map<String, dynamic> m) =>
      base64Url.encode(utf8.encode(json.encode(m))).replaceAll('=', '');
  final header = seg({'alg': 'HS256', 'typ': 'JWT'});
  final payload = seg({'sub': 'u1', 'exp': expEpochSeconds});
  return '$header.$payload.signature';
}

void main() {
  final now = DateTime.utc(2026, 1, 1, 12);
  test('valid (future exp) is not expired', () {
    final t = _fakeJwt(now.add(const Duration(hours: 5)).millisecondsSinceEpoch ~/ 1000);
    expect(isJwtExpired(t, now: now), isFalse);
  });
  test('past exp is expired', () {
    final t = _fakeJwt(now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000);
    expect(isJwtExpired(t, now: now), isTrue);
  });
  test('malformed token is treated as expired', () {
    expect(isJwtExpired('not.a.jwt', now: now), isTrue);
    expect(isJwtExpired('', now: now), isTrue);
  });
}
