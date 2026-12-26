import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/accommodation_exception.dart';
import 'package:backend/services/accommodation_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// /api/v1/accommodation/fees route handler.
///
/// - GET (student): List the authenticated student's fees.
Future<Response> onRequest(RequestContext context) async {
  switch (context.request.method) {
    case HttpMethod.get:
      return _listFees(context);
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

/// GET /api/v1/accommodation/fees
///
/// Returns the authenticated student's fee ledger.
Future<Response> _listFees(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();
    final service = AccommodationService();
    final fees = await service.getStudentFees(user.id);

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
