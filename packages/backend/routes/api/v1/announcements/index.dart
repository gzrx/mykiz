import 'dart:io';

import 'package:backend/helpers/announcement_request.dart';
import 'package:backend/helpers/pagination_helpers.dart';
import 'package:backend/helpers/response_helpers.dart';
import 'package:backend/middleware/role_guard.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/announcement_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// Handles requests to /api/v1/announcements
///
/// - GET: List announcements with pagination (any authenticated user)
/// - POST: Create a new announcement (admin only)
Future<Response> onRequest(RequestContext context) async {
  switch (context.request.method) {
    case HttpMethod.get:
      return _handleGet(context);
    case HttpMethod.post:
      return _handlePost(context);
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

/// GET /api/v1/announcements
///
/// Lists announcements with pagination. Available to any authenticated user.
Future<Response> _handleGet(RequestContext context) async {
  final pagination = parsePagination(context);

  try {
    final service = AnnouncementService();
    final result = await service.list(
      page: pagination.page,
      limit: pagination.limit,
    );

    final items = result.items.map(announcementJson).toList();

    final meta = buildPaginationMeta(
      currentPage: result.meta.currentPage,
      limit: result.meta.limit,
      totalItems: result.meta.totalItems,
    );

    return ApiResponse.success(data: items, meta: meta);
  } on ValidationException catch (e) {
    return ApiResponse.error(
      statusCode: HttpStatus.badRequest,
      code: e.code,
      message: e.message,
    );
  }
}

/// POST /api/v1/announcements
///
/// Creates a new announcement. Admin only.
Future<Response> _handlePost(RequestContext context) async {
  // Check admin role
  final forbidden = requireAdmin(context);
  if (forbidden != null) return forbidden;

  final parsed = await parseAnnouncementBody(context);
  final user = context.read<UserPayload>();

  try {
    final service = AnnouncementService();
    final announcement = await service.create(
      title: parsed.title ?? '',
      body: parsed.body ?? '',
      authorId: user.id,
      images: parsed.newImages,
    );

    return ApiResponse.created(data: announcementJson(announcement));
  } on ValidationException catch (e) {
    return ApiResponse.error(
      statusCode: HttpStatus.badRequest,
      code: e.code,
      message: e.message,
    );
  }
}
