import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/booking_exception.dart';
import 'package:backend/services/booking_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// POST /api/v1/admin/bookings/checkin-tokens
///
/// Admin-only (enforced by the /admin/bookings middleware). Body:
/// `{ "bookingId": "<uuid>" }`. Mints a one-time 60s token for a confirmed
/// booking. Returns `{ token, expiresAt }`.
///
/// Lives under /admin/bookings rather than /bookings/checkin-tokens because a
/// bare POST /bookings/checkin-tokens collides with the /bookings/<id> cancel
/// route (shelf mounts the shorter prefix first, so `<id>` swallows it). The
/// student redeem + admin status-poll routes stay under /bookings/checkin-
/// tokens/<token> — those are two segments and don't collide.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return ApiResponse.error(
      statusCode: HttpStatus.methodNotAllowed,
      code: 'METHOD_NOT_ALLOWED',
      message: 'Only POST method is allowed.',
    );
  }

  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can mint check-in tokens.',
      );
    }

    final body = await context.request.json() as Map<String, dynamic>;
    final bookingId = body['bookingId'];
    if (bookingId is! String || bookingId.trim().isEmpty) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'The "bookingId" field is required and must be a string.',
      );
    }

    final result = await const BookingService()
        .createBookingCheckinToken(bookingId: bookingId);
    return ApiResponse.success(data: result);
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
