import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/accommodation_exception.dart';
import 'package:backend/services/accommodation_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// POST /api/v1/accommodation/checkin-tokens
///
/// Admin-only. Body: `{ "applicationId": "<uuid>", "action": "check_in" | "check_out" }`.
/// Mints a one-time, 60s token and returns `{ token, expiresAt }`.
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

    final body = await parseJsonBody(context);
    final applicationId = body['applicationId'];
    final action = body['action'];

    if (applicationId is! String || applicationId.trim().isEmpty) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'The "applicationId" field is required and must be a string.',
      );
    }
    if (action is! String || action.trim().isEmpty) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'The "action" field is required and must be a string.',
      );
    }

    final service = AccommodationService();
    final result = await service.createCheckinToken(
      applicationId: applicationId,
      action: action,
    );
    return ApiResponse.success(data: result);
  } on InvalidRequestException catch (e) {
    return ApiResponse.error(
        statusCode: e.statusCode, code: e.code, message: e.message);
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
