import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/services.dart';
import 'package:dart_frog/dart_frog.dart';

/// /api/v1/places/:id
Future<Response> onRequest(RequestContext context, String id) async {
  switch (context.request.method) {
    case HttpMethod.get:
      return _get(context, id);
    case HttpMethod.patch:
      return _update(context, id);
    case HttpMethod.delete:
      return _softRemove(context, id);
    default:
      return ApiResponse.error(
        statusCode: HttpStatus.methodNotAllowed,
        code: 'METHOD_NOT_ALLOWED',
        message: 'Only GET, PATCH and DELETE are allowed.',
      );
  }
}

Future<Response> _get(RequestContext context, String id) async {
  try {
    final user = context.read<UserPayload>();
    final place = await const DirectoryService()
        .getPlace(id, includeInactive: user.isAdmin);
    return ApiResponse.success(data: place);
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

Future<Response> _update(RequestContext context, String id) async {
  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can edit places.',
      );
    }
    final body = await context.request.json() as Map<String, dynamic>;
    final place = await const DirectoryService().updatePlace(
      id,
      name: body['name'] as String?,
      category: body['category'] as String?,
      shortDescription: body['shortDescription'] as String?,
      fullDescription: body['fullDescription'] as String?,
      amenities: (body['amenities'] as List?)?.cast<String>(),
      openingHours: body['openingHours'] as String?,
      contactPhone: body['contactPhone'] as String?,
      contactWebsite: body['contactWebsite'] as String?,
      latitude: (body['latitude'] as num?)?.toDouble(),
      longitude: (body['longitude'] as num?)?.toDouble(),
      position: body['position'] as int?,
    );
    return ApiResponse.success(data: place);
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

Future<Response> _softRemove(RequestContext context, String id) async {
  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can remove places.',
      );
    }
    await const DirectoryService().setActive(id, false);
    return ApiResponse.success(data: {'id': id, 'isActive': false});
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
