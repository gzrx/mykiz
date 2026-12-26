import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/accommodation_exception.dart';
import 'package:backend/services/accommodation_service.dart';
import 'package:backend/services/payment_service.dart' show PaymentException, PaymentService;
import 'package:dart_frog/dart_frog.dart';

/// /api/v1/accommodation/applications/:id/reject route handler.
///
/// - POST: Reject a submitted application with mandatory reason (admin only).
Future<Response> onRequest(RequestContext context, String id) async {
  switch (context.request.method) {
    case HttpMethod.post:
      return _reject(context, id);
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

/// POST /api/v1/accommodation/applications/:id/reject
///
/// Admin only. Expects JSON body: { "reason": "..." }
Future<Response> _reject(RequestContext context, String id) async {
  try {
    final user = context.read<UserPayload>();

    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can reject applications.',
      );
    }

    final body = await parseJsonBody(context);
    final reason = body['reason'] as String?;

    if (reason == null || reason.trim().isEmpty) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'The "reason" field is required.',
      );
    }

    final service = AccommodationService();
    final application = await service.rejectApplication(id, reason: reason);

    // Refund any paid deposit for this application. A no-op if no deposit
    // was paid (PaymentService.refundDeposit checks and returns early).
    //
    // The rejection has already been committed at this point, so a refund
    // failure must NOT surface as a 500 (which would look like the rejection
    // never happened). Instead, report the refund failure alongside the
    // otherwise-successful rejection response.
    try {
      await PaymentService().refundDeposit(applicationId: id);
    } on PaymentException catch (e) {
      return Response.json(
        body: {
          'data': application.toJson(),
          'meta': null,
          'refundFailed': true,
          'refundError': e.message,
        },
      );
    }

    return ApiResponse.success(data: application.toJson());
  } on InvalidRequestException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message,
    );
  } on AccommodationException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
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
