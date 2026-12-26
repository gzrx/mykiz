// stripe_signature_test.dart — HMAC-SHA256 over "t.payload" per Stripe spec
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:backend/services/payment_service.dart';
import 'package:test/test.dart';

void main() {
  test('accepts a correctly signed payload', () {
    const secret = 'whsec_test';
    const payload = '{"id":"evt_1"}';
    final t = 1720000000;
    final sig = Hmac(sha256, utf8.encode(secret))
        .convert(utf8.encode('$t.$payload'))
        .toString();
    final header = 't=$t,v1=$sig';
    final ok = PaymentService().verifyStripeSignature(
        payload: payload,
        header: header,
        secret: secret,
        now: DateTime.fromMillisecondsSinceEpoch(t * 1000)
            .add(const Duration(minutes: 1)));
    expect(ok, isTrue);
  });
  test('rejects a tampered payload', () {
    const secret = 'whsec_test';
    final t = 1720000000;
    final header = 't=$t,v1=deadbeef';
    expect(
        PaymentService().verifyStripeSignature(
            payload: '{}',
            header: header,
            secret: secret,
            now: DateTime.fromMillisecondsSinceEpoch(t * 1000)),
        isFalse);
  });
}
