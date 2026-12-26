import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/services.dart';
import 'package:dart_frog/dart_frog.dart';

/// DELETE /api/v1/places/:id/images/:imageId — admin removes a place image.
Future<Response> onRequest(
  RequestContext context,
  String id,
  String imageId,
) async {
  if (context.request.method != HttpMethod.delete) {
    return ApiResponse.error(
      statusCode: HttpStatus.methodNotAllowed,
      code: 'METHOD_NOT_ALLOWED',
      message: 'Only DELETE is allowed.',
    );
  }
  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can remove place images.',
      );
    }
    await const DirectoryService().removeImage(id, imageId);
    return ApiResponse.success(data: {'id': imageId, 'deleted': true});
  } on DirectoryException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message,
    );
  } catch (_) {
    return ApiResponse.error(
      statusCode: HttpStatus.internalServerError,
      code: 'INTERNAL_ERROR',
      message: 'An unexpected error occurred.',
    );
  }
}
