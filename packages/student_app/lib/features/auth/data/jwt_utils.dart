import 'dart:convert';

/// Returns true if [token]'s `exp` claim is at or before [now] (default: now),
/// or if the token cannot be parsed / has no `exp`. Fails closed so an
/// unreadable token forces a fresh login rather than a false "authenticated".
bool isJwtExpired(String token, {DateTime? now}) {
  final clock = (now ?? DateTime.now()).toUtc();
  try {
    final parts = token.split('.');
    if (parts.length != 3) return true;
    var payload = parts[1].replaceAll('-', '+').replaceAll('_', '/');
    payload = payload.padRight((payload.length + 3) & ~3, '=');
    final map = json.decode(utf8.decode(base64.decode(payload)))
        as Map<String, dynamic>;
    final exp = map['exp'];
    if (exp is! int) return true;
    final expiry = DateTime.fromMillisecondsSinceEpoch(exp * 1000, isUtc: true);
    return !expiry.isAfter(clock);
  } catch (_) {
    return true;
  }
}
