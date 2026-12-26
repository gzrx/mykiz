import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shared_core/shared_core.dart';

import 'accommodation_service.dart';
import 'database.dart';

/// Error thrown by [PaymentService] for Stripe/payment-domain failures.
class PaymentException implements Exception {
  const PaymentException({required this.code, required this.message});

  final String code;
  final String message;

  @override
  String toString() => 'PaymentException($code): $message';
}

/// Service responsible for Stripe REST integration: hosted checkout session
/// creation, webhook signature verification + handling, and refunds.
///
/// Stripe has no official Dart SDK, so this talks to the Stripe REST API
/// directly over HTTPS using the account's secret key.
class PaymentService {
  PaymentService({AccommodationService? accommodationService, http.Client? httpClient})
      : _accommodationService = accommodationService ?? AccommodationService(),
        _httpClient = httpClient ?? http.Client();

  final AccommodationService _accommodationService;
  final http.Client _httpClient;

  static const _apiBase = 'https://api.stripe.com/v1';
  static const _signatureTolerance = Duration(minutes: 5);

  String get _secretKey =>
      Platform.environment['STRIPE_SECRET_KEY'] ??
      (throw const PaymentException(
        code: 'CONFIG_ERROR',
        message: 'STRIPE_SECRET_KEY is not set.',
      ));

  String get _webhookSecret =>
      Platform.environment['STRIPE_WEBHOOK_SECRET'] ??
      (throw const PaymentException(
        code: 'CONFIG_ERROR',
        message: 'STRIPE_WEBHOOK_SECRET is not set.',
      ));

  String get _successUrl =>
      Platform.environment['STRIPE_SUCCESS_URL'] ??
      (throw const PaymentException(
        code: 'CONFIG_ERROR',
        message: 'STRIPE_SUCCESS_URL is not set.',
      ));

  String get _cancelUrl =>
      Platform.environment['STRIPE_CANCEL_URL'] ??
      (throw const PaymentException(
        code: 'CONFIG_ERROR',
        message: 'STRIPE_CANCEL_URL is not set.',
      ));

  // ---------------------------------------------------------------------------
  // Checkout
  // ---------------------------------------------------------------------------

  /// Creates a Stripe Checkout Session (hosted checkout) for the given fee,
  /// persists the returned session id on the fee row, and returns the
  /// checkout `url` for the client to redirect to.
  Future<String> createCheckoutSession({required String feeId}) async {
    final fee = await _accommodationService.getFeeById(feeId);
    if (fee == null) {
      throw const PaymentException(
        code: 'NOT_FOUND',
        message: 'Fee not found.',
      );
    }

    final application = await _accommodationService.getApplication(
      fee.applicationId,
      userId: '',
      role: 'admin',
    );

    final unitAmount = (fee.amount * 100).round();
    final productName = _productName(fee: fee, application: application);

    final body = <String, String>{
      'mode': 'payment',
      'success_url': _successUrl,
      'cancel_url': _cancelUrl,
      'line_items[0][price_data][currency]': 'myr',
      'line_items[0][price_data][unit_amount]': unitAmount.toString(),
      'line_items[0][price_data][product_data][name]': productName,
      'line_items[0][quantity]': '1',
      'metadata[fee_id]': fee.id,
      'metadata[application_id]': fee.applicationId,
      'payment_intent_data[metadata][fee_id]': fee.id,
    };

    final response = await _httpClient.post(
      Uri.parse('$_apiBase/checkout/sessions'),
      headers: {
        'Authorization': 'Bearer $_secretKey',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: body,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PaymentException(
        code: 'STRIPE_ERROR',
        message: 'Stripe checkout session creation failed: '
            '${response.statusCode} ${response.body}',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final sessionId = json['id'] as String;
    final url = json['url'] as String;

    // Persist the session id for reference/support lookups. The webhook
    // matches the fee by its primary key (metadata.fee_id), not this column,
    // because this UPDATE overwrites stripe_session_id on every checkout
    // attempt for the same fee.
    await Database.query(
      'UPDATE accommodation_fees SET stripe_session_id = @sessionId '
      'WHERE id = @feeId',
      parameters: {'sessionId': sessionId, 'feeId': fee.id},
    );

    return url;
  }

  /// Human-facing Stripe line item name for a fee.
  String _productName({
    required Fee fee,
    required AccommodationApplication application,
  }) {
    final roomLabel = RoomPricing.label(application.roomType);
    if (fee.kind == 'deposit') {
      return 'Deposit — $roomLabel';
    }
    final period = fee.periodMonth;
    final monthLabel = period != null ? _monthYearLabel(period) : '';
    return 'Rent $monthLabel — $roomLabel'.trim();
  }

  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _monthYearLabel(DateTime date) =>
      '${_monthNames[date.month - 1]} ${date.year}';

  // ---------------------------------------------------------------------------
  // Webhook
  // ---------------------------------------------------------------------------

  /// Verifies and processes an inbound Stripe webhook event.
  ///
  /// Throws [PaymentException] if the signature does not verify. Currently
  /// handles `checkout.session.completed`; all other event types are
  /// no-ops. Idempotent — relies on [AccommodationService.markFeePaid]'s
  /// idempotent `unpaid` → `paid` transition.
  Future<void> handleWebhook({
    required String rawBody,
    required String signatureHeader,
  }) async {
    final verified = verifyStripeSignature(
      payload: rawBody,
      header: signatureHeader,
      secret: _webhookSecret,
    );
    if (!verified) {
      throw const PaymentException(
        code: 'INVALID_SIGNATURE',
        message: 'Stripe webhook signature verification failed.',
      );
    }

    final event = jsonDecode(rawBody) as Map<String, dynamic>;
    final type = event['type'] as String?;
    if (type != 'checkout.session.completed') return;

    final dataObject =
        (event['data'] as Map<String, dynamic>)['object'] as Map<String, dynamic>;
    final metadata = dataObject['metadata'] as Map<String, dynamic>?;
    final feeId = metadata?['fee_id'] as String?;
    final paymentIntentId = dataObject['payment_intent'] as String?;
    final sessionId = dataObject['id'] as String?;

    if (feeId == null || paymentIntentId == null) {
      return;
    }

    await _accommodationService.markFeePaid(
      feeId: feeId,
      paymentIntentId: paymentIntentId,
      sessionId: sessionId,
    );
  }

  /// Verifies a Stripe webhook signature header (`t=...,v1=...`) per the
  /// Stripe spec: `HMAC-SHA256(secret, "$t.$payload")`, compared in constant
  /// time, rejecting timestamps older than [now] by more than 5 minutes.
  bool verifyStripeSignature({
    required String payload,
    required String header,
    required String secret,
    DateTime? now,
  }) {
    String? timestampStr;
    final signatures = <String>[];
    for (final part in header.split(',')) {
      final kv = part.split('=');
      if (kv.length < 2) continue;
      final key = kv[0].trim();
      final value = part.substring(part.indexOf('=') + 1).trim();
      if (key == 't') {
        timestampStr = value;
      } else if (key == 'v1') {
        signatures.add(value);
      }
    }

    if (timestampStr == null || signatures.isEmpty) return false;

    final timestampSeconds = int.tryParse(timestampStr);
    if (timestampSeconds == null) return false;

    final eventTime =
        DateTime.fromMillisecondsSinceEpoch(timestampSeconds * 1000, isUtc: true);
    final effectiveNow = now?.toUtc() ?? DateTime.now().toUtc();
    final diff = effectiveNow.difference(eventTime).abs();
    if (diff > _signatureTolerance) return false;

    final signedPayload = '$timestampStr.$payload';
    final expected = Hmac(sha256, utf8.encode(secret))
        .convert(utf8.encode(signedPayload))
        .toString();

    for (final sig in signatures) {
      if (_constantTimeEquals(sig, expected)) return true;
    }
    return false;
  }

  /// Constant-time string comparison to avoid timing attacks on signature
  /// verification.
  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }

  // ---------------------------------------------------------------------------
  // Refund
  // ---------------------------------------------------------------------------

  /// Refunds the deposit for [applicationId] via the Stripe REST API.
  ///
  /// Looks up the deposit's `payment_intent` id via
  /// [AccommodationService.getPaidDepositIntentId] (a no-op if already
  /// refunded / not paid), calls the Stripe refund API, and ONLY on a
  /// confirmed 2xx response marks the deposit `refunded` via
  /// [AccommodationService.markDepositRefunded]. This ordering ensures the DB
  /// never shows `refunded` for a Stripe call that actually failed.
  Future<void> refundDeposit({required String applicationId}) async {
    final paymentIntentId =
        await _accommodationService.getPaidDepositIntentId(applicationId);
    if (paymentIntentId == null) return;

    final response = await _httpClient.post(
      Uri.parse('$_apiBase/refunds'),
      headers: {
        'Authorization': 'Bearer $_secretKey',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {'payment_intent': paymentIntentId},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PaymentException(
        code: 'STRIPE_ERROR',
        message:
            'Stripe refund failed: ${response.statusCode} ${response.body}',
      );
    }

    await _accommodationService.markDepositRefunded(applicationId);
  }
}
