import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/accommodation_exception.dart';
import 'package:backend/services/accommodation_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// PATCH /api/v1/accommodation/blocks/:id — rename/(de)activate (admin only).
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.patch) {
    return ApiResponse.error(
      statusCode: HttpStatus.methodNotAllowed,
      code: 'METHOD_NOT_ALLOWED',
      message: 'Only PATCH is allowed.',
    );
  }
  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can modify blocks.',
      );
    }
    final body = await parseJsonBody(context);
    final block = await AccommodationService().updateBlock(
      id,
      name: body['name'] as String?,
      isActive: body['isActive'] as bool?,
    );
    return ApiResponse.success(data: block.toJson());
  } on AccommodationException catch (e) {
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
