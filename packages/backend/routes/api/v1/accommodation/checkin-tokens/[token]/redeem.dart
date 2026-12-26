import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/middleware/role_guard.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/accommodation_exception.dart';
import 'package:backend/services/accommodation_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// POST /api/v1/accommodation/checkin-tokens/:token/redeem
///
/// Student-only. Commits the check-in/out for the token's application,
/// provided the logged-in student owns it. Returns the updated application.
Future<Response> onRequest(RequestContext context, String token) async {
  if (context.request.method != HttpMethod.post) {
    return ApiResponse.error(
      statusCode: HttpStatus.methodNotAllowed,
      code: 'METHOD_NOT_ALLOWED',
      message: 'Only POST method is allowed.',
    );
  }

  final forbidden = requireRole(context, 'student');
  if (forbidden != null) return forbidden;

  try {
    final user = context.read<UserPayload>();
    final service = AccommodationService();
    final application = await service.redeemCheckinToken(
      token: token,
      studentId: user.id,
    );
    return ApiResponse.success(data: application.toJson());
  } on AccommodationException catch (e) {
    return ApiResponse.error(
        statusCode: e.statusCode, code: e.code, message: e.message);
  } catch (e) {
    return ApiResponse.error(
      statusCode: HttpStatus.internalServerError,
      code: 'INTERNAL_ERROR',
      message: 'An unexpected error occurred.',
    );
  }
}
