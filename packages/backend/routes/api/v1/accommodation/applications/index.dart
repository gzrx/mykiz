import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/accommodation_exception.dart';
import 'package:backend/services/accommodation_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// /api/v1/accommodation/applications route handler.
///
/// - POST (student only): Submit a new application
/// - GET (admin only): List applications with pagination and filters
Future<Response> onRequest(RequestContext context) async {
  switch (context.request.method) {
    case HttpMethod.post:
      return _submitApplication(context);
    case HttpMethod.get:
      return _listApplications(context);
    default:
      return Response.json(
        statusCode: HttpStatus.methodNotAllowed,
        body: {
          'error': {
            'code': 'METHOD_NOT_ALLOWED',
            'message': 'Only GET and POST methods are allowed.',
          },
        },
      );
  }
}

/// POST /api/v1/accommodation/applications
///
/// Student submits a new monthly-room accommodation application.
/// Body fields: roomType, tenancyStart, tenancyEnd (ISO date strings).
Future<Response> _submitApplication(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();

    if (!user.isStudent) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only students can submit applications.',
      );
    }

    final body = await parseJsonBody(context);
    final roomType = body['roomType'] as String?;
    final tenancyStartStr = body['tenancyStart'] as String?;
    final tenancyEndStr = body['tenancyEnd'] as String?;

    if (roomType == null) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'The "roomType" field is required.',
      );
    }

    final tenancyStart =
        tenancyStartStr != null ? DateTime.tryParse(tenancyStartStr) : null;
    final tenancyEnd =
        tenancyEndStr != null ? DateTime.tryParse(tenancyEndStr) : null;

    if (tenancyStart == null || tenancyEnd == null) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message:
            'The "tenancyStart" and "tenancyEnd" fields must be valid ISO '
            'date strings.',
      );
    }

    final service = AccommodationService();
    final result = await service.submitApplication(
      studentId: user.id,
      roomType: roomType,
      tenancyStart: tenancyStart,
      tenancyEnd: tenancyEnd,
    );

    return ApiResponse.created(data: {
      'application': result.app.toJson(),
      'depositFeeId': result.depositFeeId,
    });
  } on InvalidRequestException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message,
    );
  } on AccommodationException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message,
    );
  } catch (e) {
    return ApiResponse.error(
      statusCode: HttpStatus.internalServerError,
      code: 'INTERNAL_ERROR',
      message: 'An unexpected error occurred.',
    );
  }
}

/// GET /api/v1/accommodation/applications
///
/// Admin-only listing with pagination and optional filters:
/// - ?status=submitted|approved|...
/// - ?roomType=single|twin_sharing
/// - ?page=1&limit=20
Future<Response> _listApplications(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();

    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can list applications.',
      );
    }

    final pagination = parsePagination(context);
    final queryParams = context.request.uri.queryParameters;

    final status = queryParams['status'];
    final roomType = queryParams['roomType'];

    final service = AccommodationService();
    final result = await service.listApplications(
      page: pagination.page,
      limit: pagination.limit,
      status: status,
      roomType: roomType,
    );

    final applications = (result['applications']! as List)
        .map((a) => (a as dynamic).toJson())
        .toList();
    final meta = result['meta']! as Map<String, dynamic>;

    return ApiResponse.success(data: applications, meta: meta);
  } on InvalidRequestException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message,
    );
  } on AccommodationException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message,
    );
  } catch (e) {
    return ApiResponse.error(
      statusCode: HttpStatus.internalServerError,
      code: 'INTERNAL_ERROR',
      message: 'An unexpected error occurred.',
    );
  }
}
