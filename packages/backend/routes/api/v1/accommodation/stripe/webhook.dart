import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/services/payment_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// /api/v1/accommodation/stripe/webhook route handler.
///
/// - POST: Stripe webhook receiver. Publicly reachable (exempted from JWT
///   auth in `_middleware.dart`) — authenticity is instead established via
///   Stripe's signature header. Must NOT read [UserPayload].
Future<Response> onRequest(RequestContext context) async {
  switch (context.request.method) {
    case HttpMethod.post:
      return _webhook(context);
    default:
      return Response.json(
        statusCode: HttpStatus.methodNotAllowed,
        body: {
          'error': {
            'code': 'METHOD_NOT_ALLOWED',
            'message': 'Only POST method is allowed for this endpoint.',
          },
        },
      );
  }
}

/// POST /api/v1/accommodation/stripe/webhook
Future<Response> _webhook(RequestContext context) async {
  try {
    final rawBody = await context.request.body();
    final signature = context.request.headers['stripe-signature'];

    if (signature == null) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'INVALID_SIGNATURE',
        message: 'Missing Stripe-Signature header.',
      );
    }

    await PaymentService().handleWebhook(
      rawBody: rawBody,
      signatureHeader: signature,
    );

    return Response.json(body: {'received': true});
  } on PaymentException catch (e) {
    return ApiResponse.error(
      statusCode: HttpStatus.badRequest,
      code: e.code,
      message: e.message,
    );
  } catch (e) {
    return ApiResponse.error(
      statusCode: HttpStatus.internalServerError,
      code: 'INTERNAL_ERROR',
      message: 'An unexpected error occurred.',
    );
  }
}
