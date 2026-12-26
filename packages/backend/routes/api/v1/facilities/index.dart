import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/booking_exception.dart';
import 'package:backend/services/booking_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// /api/v1/facilities route handler.
///
/// - GET: List active facilities (any authenticated user)
/// - POST: Create a facility (admin only)
Future<Response> onRequest(RequestContext context) async {
  switch (context.request.method) {
    case HttpMethod.get:
      return _listFacilities();
    case HttpMethod.post:
      return _createFacility(context);
    default:
      return ApiResponse.error(
        statusCode: HttpStatus.methodNotAllowed,
        code: 'METHOD_NOT_ALLOWED',
        message: 'Only GET and POST are allowed.',
      );
  }
}

Future<Response> _listFacilities() async {
  try {
    final facilities = await const BookingService().listFacilities();
    // Return only active facilities for student view
    final active = facilities.where((f) => f.isActive).toList();
    return ApiResponse.success(
      data: active.map((f) => f.toJson()).toList(),
    );
  } on BookingException catch (e) {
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

Future<Response> _createFacility(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can create facilities.',
      );
    }
    final body = await context.request.json() as Map<String, dynamic>;
    final name = body['name'];
    final capacity = body['capacity'];
    if (name is! String || capacity is! int) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'The "name" (string) and "capacity" (int) fields are required.',
      );
    }
    final facility = await const BookingService().createFacility(
      name: name,
      capacity: capacity,
      description: body['description'] as String?,
      approvalMode: (body['approvalMode'] as String?) ?? 'manual',
    );
    return ApiResponse.success(data: facility.toJson());
  } on BookingException catch (e) {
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
