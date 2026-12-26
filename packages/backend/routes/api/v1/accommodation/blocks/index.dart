import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/accommodation_exception.dart';
import 'package:backend/services/accommodation_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// GET  /api/v1/accommodation/blocks   — list (admins may pass includeInactive)
/// POST /api/v1/accommodation/blocks   — create a block (admin only)
Future<Response> onRequest(RequestContext context) async {
  switch (context.request.method) {
    case HttpMethod.get:
      return _list(context);
    case HttpMethod.post:
      return _create(context);
    default:
      return ApiResponse.error(
        statusCode: HttpStatus.methodNotAllowed,
        code: 'METHOD_NOT_ALLOWED',
        message: 'Only GET and POST are allowed.',
      );
  }
}

Future<Response> _list(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();
    final includeInactive = user.isAdmin &&
        context.request.uri.queryParameters['includeInactive'] == 'true';
    final service = AccommodationService();
    final blocks = await service.listBlocks(includeInactive: includeInactive);
    return ApiResponse.success(data: blocks.map((b) => b.toJson()).toList());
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

Future<Response> _create(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can create blocks.',
      );
    }
    final body = await parseJsonBody(context);
    final name = body['name'] as String?;
    if (name == null || name.trim().isEmpty) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'The "name" field is required.',
      );
    }
    final block = await AccommodationService().createBlock(name);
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
