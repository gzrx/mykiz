import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/complaint_service.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:http_parser/http_parser.dart';

/// /api/v1/complaints route handler.
///
/// - GET: List complaints with role-based scoping (any authenticated user)
/// - POST: Submit a new complaint with optional image (multipart)
Future<Response> onRequest(RequestContext context) async {
  switch (context.request.method) {
    case HttpMethod.get:
      return _listComplaints(context);
    case HttpMethod.post:
      return _submitComplaint(context);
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

/// GET /api/v1/complaints
///
/// Lists complaints with pagination and role-based scoping.
/// Students see only their own complaints; Admins see all.
Future<Response> _listComplaints(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();
    final pagination = parsePagination(context);
    final query = context.request.uri.queryParameters;

    final service = ComplaintService();
    final result = await service.list(
      page: pagination.page,
      limit: pagination.limit,
      requesterId: user.id,
      requesterRole: user.role,
      status: query['status'],
      q: query['q'],
      hasImage: query['hasImage'] == null ? null : query['hasImage'] == 'true',
      sort: query['sort'] ?? 'newest',
    );

    final complaintsJson = result.complaints.map((c) => c.toJson()).toList();

    return ApiResponse.success(
      data: complaintsJson,
      meta: result.meta.toJson(),
    );
  } on InvalidRequestException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message,
    );
  } on ComplaintException catch (e) {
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

/// POST /api/v1/complaints
///
/// Submits a new complaint. Student only — returns 403 for admins.
/// Accepts multipart form data with fields: description, location
/// and optional file part: image (JPEG/PNG, max 5 MB).
Future<Response> _submitComplaint(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();

    // Only students can submit complaints
    if (user.role != 'student') {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only students can submit complaints.',
      );
    }

    // Parse multipart form data
    final contentType = context.request.headers['content-type'] ?? '';

    String description = '';
    String location = '';
    String category = 'other';
    final images = <ComplaintImage>[];

    if (contentType.contains('multipart/form-data')) {
      // Parse multipart boundary
      final mediaType = MediaType.parse(contentType);
      final boundary = mediaType.parameters['boundary'];

      if (boundary == null) {
        return ApiResponse.error(
          statusCode: HttpStatus.badRequest,
          code: 'INVALID_REQUEST',
          message: 'Missing multipart boundary.',
        );
      }

      // Read raw body bytes by collecting the stream
      final bodyStream = context.request.bytes();
      final chunks = <List<int>>[];
      await for (final chunk in bodyStream) {
        chunks.add(chunk);
      }
      final bodyBytes =
          chunks.fold<List<int>>([], (prev, chunk) => prev..addAll(chunk));

      // Parse multipart parts
      final parts = parseMultipart(bodyBytes, boundary);

      for (final part in parts) {
        final disposition = part.headers['content-disposition'] ?? '';
        final name = multipartFieldName(disposition);

        if (name == 'description') {
          description = utf8.decode(part.body);
        } else if (name == 'location') {
          location = utf8.decode(part.body);
        } else if (name == 'category') {
          category = utf8.decode(part.body);
        } else if (name == 'image') {
          images.add((
            bytes: Uint8List.fromList(part.body),
            mime: part.headers['content-type'] ?? 'application/octet-stream',
          ));
        }
      }
    } else {
      // Fallback: try to parse as JSON for non-multipart requests
      try {
        final body = await context.request.json() as Map<String, dynamic>;
        description = (body['description'] as String?) ?? '';
        location = (body['location'] as String?) ?? '';
        category = (body['category'] as String?) ?? 'other';
      } catch (_) {
        return ApiResponse.error(
          statusCode: HttpStatus.badRequest,
          code: 'INVALID_REQUEST',
          message: 'Request must be multipart/form-data or valid JSON.',
        );
      }
    }

    final service = ComplaintService();
    final complaint = await service.submit(
      description: description,
      location: location,
      studentId: user.id,
      category: category,
      images: images,
    );

    return ApiResponse.created(data: complaint.toJson());
  } on ComplaintException catch (e) {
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
