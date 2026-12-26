import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/services.dart';
import 'package:dart_frog/dart_frog.dart';

/// /api/v1/places
/// - GET: list places. Students see active only. Admin may pass
///   ?include_inactive=true. Optional ?category= filter.
/// - POST: create a place (admin only).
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
    final params = context.request.uri.queryParameters;
    final includeInactive =
        user.isAdmin && params['include_inactive'] == 'true';
    final places = await const DirectoryService().listPlaces(
      includeInactive: includeInactive,
      category: params['category'],
    );
    return ApiResponse.success(data: places);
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

Future<Response> _create(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can create places.',
      );
    }
    final body = await context.request.json() as Map<String, dynamic>;
    final place = await const DirectoryService().createPlace(
      name: body['name'] as String? ?? '',
      category: body['category'] as String? ?? '',
      shortDescription: body['shortDescription'] as String? ?? '',
      fullDescription: body['fullDescription'] as String? ?? '',
      amenities: (body['amenities'] as List?)?.cast<String>() ?? const [],
      openingHours: body['openingHours'] as String?,
      contactPhone: body['contactPhone'] as String?,
      contactWebsite: body['contactWebsite'] as String?,
      latitude: (body['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (body['longitude'] as num?)?.toDouble() ?? 0,
    );
    return ApiResponse.created(data: place);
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
