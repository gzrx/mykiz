import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/services.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:http_parser/http_parser.dart';

/// POST /api/v1/places/:id/images — admin uploads one image (multipart).
/// File field `image`; optional text field `asCover=true`.
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.post) {
    return ApiResponse.error(
      statusCode: HttpStatus.methodNotAllowed,
      code: 'METHOD_NOT_ALLOWED',
      message: 'Only POST is allowed.',
    );
  }
  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can upload place images.',
      );
    }

    final contentType = context.request.headers['content-type'] ?? '';
    if (!contentType.contains('multipart/form-data')) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'Expected multipart/form-data.',
      );
    }
    final boundary = MediaType.parse(contentType).parameters['boundary'];
    if (boundary == null) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'Missing multipart boundary.',
      );
    }

    final chunks = <List<int>>[];
    await for (final chunk in context.request.bytes()) {
      chunks.add(chunk);
    }
    final bodyBytes = chunks.fold<List<int>>([], (p, c) => p..addAll(c));
    final parts = parseMultipart(bodyBytes, boundary);

    Uint8List? imageBytes;
    var mime = 'application/octet-stream';
    var asCover = false;
    for (final part in parts) {
      final name =
          multipartFieldName(part.headers['content-disposition'] ?? '');
      if (name == 'image') {
        imageBytes = Uint8List.fromList(part.body);
        mime = part.headers['content-type'] ?? mime;
      } else if (name == 'asCover') {
        asCover = utf8.decode(part.body).trim() == 'true';
      }
    }

    if (imageBytes == null) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'An "image" file field is required.',
      );
    }

    final ref = await const DirectoryService()
        .addImage(id, imageBytes, mime, asCover: asCover);
    return ApiResponse.created(data: ref);
  } on DirectoryException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
      code: e.code,
      message: e.message,
    );
  } on ImageStorageException catch (e) {
    return ApiResponse.error(
      statusCode: HttpStatus.badRequest,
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
