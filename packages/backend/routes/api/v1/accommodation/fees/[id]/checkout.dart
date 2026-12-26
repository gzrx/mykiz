import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/accommodation_exception.dart';
import 'package:backend/services/accommodation_service.dart';
import 'package:backend/services/payment_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// /api/v1/accommodation/fees/:id/checkout route handler.
///
/// - POST (student): Creates a Stripe Checkout session for the fee and
///   returns its redirect URL.
Future<Response> onRequest(RequestContext context, String id) async {
  switch (context.request.method) {
    case HttpMethod.post:
      return _checkout(context, id);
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

/// POST /api/v1/accommodation/fees/:id/checkout
///
/// Verifies the fee belongs to the caller and is unpaid, then returns a
/// Stripe hosted checkout URL.
Future<Response> _checkout(RequestContext context, String id) async {
  try {
    final user = context.read<UserPayload>();

    final service = AccommodationService();
    final fee = await service.getFeeById(id);

    // Return the same 404 whether the fee doesn't exist or simply isn't
    // owned by the caller, so the response can't be used as an oracle to
    // probe for other students' fee IDs.
    if (fee == null || fee.studentId != user.id) {
      return ApiResponse.error(
        statusCode: HttpStatus.notFound,
        code: 'NOT_FOUND',
        message: 'Fee not found.',
      );
    }

    if (fee.status != 'unpaid') {
      return ApiResponse.error(
        statusCode: HttpStatus.conflict,
        code: 'FEE_NOT_PAYABLE',
        message: 'This fee is not in an unpaid state.',
      );
    }

    final url = await PaymentService().createCheckoutSession(feeId: id);

    return ApiResponse.success(data: {'url': url});
  } on AccommodationException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message,
    );
  } on PaymentException catch (e) {
    return ApiResponse.error(
      statusCode: e.code == 'NOT_FOUND'
          ? HttpStatus.notFound
          : HttpStatus.badGateway,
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
