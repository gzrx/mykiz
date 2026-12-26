import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/complaint_service.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:http_parser/http_parser.dart';

/// /api/v1/complaints/:id route handler.
///
/// - GET: Retrieve a single complaint by ID with ownership check.
/// - PATCH: Edit a complaint (owner + `submitted` only; enforced in service).
/// - DELETE: Reject deletion (immutability).
Future<Response> onRequest(RequestContext context, String id) async {
  switch (context.request.method) {
    case HttpMethod.get:
      return _getComplaint(context, id);
    case HttpMethod.patch:
      return _updateComplaint(context, id);
    case HttpMethod.delete:
      return _rejectDeletion();
    default:
      return Response.json(
        statusCode: HttpStatus.methodNotAllowed,
        body: {
          'error': {
            'code': 'METHOD_NOT_ALLOWED',
            'message': 'Only GET, PATCH, and DELETE are allowed.',
          },
        },
      );
  }
}

/// GET /api/v1/complaints/:id
Future<Response> _getComplaint(RequestContext context, String id) async {
  try {
    final user = context.read<UserPayload>();
    final service = ComplaintService();
    final complaint = await service.getById(
      id,
      requesterId: user.id,
      requesterRole: user.role,
    );
    return ApiResponse.success(data: complaint.toJson());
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

/// PATCH /api/v1/complaints/:id
///
/// Edits description/location/category and adds/removes images. The service
/// enforces that only the owning student may edit and only while `submitted`.
/// Accepts multipart/form-data: text fields `description`, `location`,
/// `category`; repeated `image` file parts to add; repeated `remove` text
/// fields naming object keys to delete.
Future<Response> _updateComplaint(RequestContext context, String id) async {
  try {
    final user = context.read<UserPayload>();

    String? description;
    String? location;
    String? category;
    final addImages = <ComplaintImage>[];
    final removeKeys = <String>[];

    final contentType = context.request.headers['content-type'] ?? '';
    if (contentType.contains('multipart/form-data')) {
      final mediaType = MediaType.parse(contentType);
      final boundary = mediaType.parameters['boundary'];
      if (boundary == null) {
        return ApiResponse.error(
          statusCode: HttpStatus.badRequest,
          code: 'INVALID_REQUEST',
          message: 'Missing multipart boundary.',
        );
      }
      final chunks = <List<int>>[];
      await for (final chunk in context.request.bytes()) {
        chunks.add(chunk);
      }
      final bodyBytes =
          chunks.fold<List<int>>([], (prev, chunk) => prev..addAll(chunk));
      final parts = parseMultipart(bodyBytes, boundary);
      for (final part in parts) {
        final name =
            multipartFieldName(part.headers['content-disposition'] ?? '');
        switch (name) {
          case 'description':
            description = utf8.decode(part.body);
          case 'location':
            location = utf8.decode(part.body);
          case 'category':
            category = utf8.decode(part.body);
          case 'remove':
            removeKeys.add(utf8.decode(part.body));
          case 'image':
            addImages.add((
              bytes: Uint8List.fromList(part.body),
              mime: part.headers['content-type'] ?? 'application/octet-stream',
            ));
        }
      }
    } else {
      final body = await parseJsonBody(context);
      description = body['description'] as String?;
      location = body['location'] as String?;
      category = body['category'] as String?;
      final remove = body['remove'];
      if (remove is List) {
        removeKeys.addAll(remove.map((e) => e.toString()));
      }
    }

    final service = ComplaintService();
    final complaint = await service.update(
      id,
      requesterId: user.id,
      description: description,
      location: location,
      category: category,
      addImages: addImages,
      removeKeys: removeKeys,
    );
    return ApiResponse.success(data: complaint.toJson());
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

/// Rejects any deletion attempt on a complaint (immutability rule).
Response _rejectDeletion() {
  try {
    ComplaintService().rejectDeletion();
  } on ComplaintException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message,
    );
  }
}
