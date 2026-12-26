import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/accommodation_exception.dart';
import 'package:backend/services/accommodation_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// /api/v1/accommodation/applications/:id/fees route handler.
///
/// - GET: List an application's fee ledger (admin only).
Future<Response> onRequest(RequestContext context, String id) async {
  switch (context.request.method) {
    case HttpMethod.get:
      return _listFees(context, id);
    default:
      return Response.json(
        statusCode: HttpStatus.methodNotAllowed,
        body: {
          'error': {
            'code': 'METHOD_NOT_ALLOWED',
            'message': 'Only GET method is allowed for this endpoint.',
          },
        },
      );
  }
}

/// GET /api/v1/accommodation/applications/:id/fees
///
/// Admin only. Returns the application's full fee ledger (deposit + monthly
/// rent), accruing any newly-due monthly fees first.
Future<Response> _listFees(RequestContext context, String id) async {
  try {
    final user = context.read<UserPayload>();

    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can view application fees.',
      );
    }

    final service = AccommodationService();
    final fees = await service.getApplicationFees(id);

    return ApiResponse.success(
      data: {'fees': fees.map((f) => f.toJson()).toList()},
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
