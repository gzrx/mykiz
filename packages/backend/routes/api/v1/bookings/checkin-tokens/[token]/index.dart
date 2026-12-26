import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/booking_exception.dart';
import 'package:backend/services/booking_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// GET /api/v1/bookings/checkin-tokens/:token
///
/// Admin-only. Returns `{ "status": "pending" | "used" | "expired" }`.
Future<Response> onRequest(RequestContext context, String token) async {
  if (context.request.method != HttpMethod.get) {
    return ApiResponse.error(
      statusCode: HttpStatus.methodNotAllowed,
      code: 'METHOD_NOT_ALLOWED',
      message: 'Only GET method is allowed.',
    );
  }

  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can read token status.',
      );
    }

    final status =
        await const BookingService().getBookingCheckinTokenStatus(token);
    return ApiResponse.success(data: {'status': status});
  } on BookingException catch (e) {
    return ApiResponse.error(
        statusCode: e.statusCode, code: e.code, message: e.message);
  } catch (_) {
    return ApiResponse.error(
      statusCode: HttpStatus.internalServerError,
      code: 'INTERNAL_ERROR',
      message: 'An unexpected error occurred.',
    );
  }
}
