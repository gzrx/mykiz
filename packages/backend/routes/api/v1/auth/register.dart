import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:backend/helpers/multipart_helpers.dart';
import 'package:backend/services/auth_service.dart';
import 'package:backend/services/image_storage_service.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:http_parser/http_parser.dart';

final _matricPattern = RegExp(r'^[A-Za-z]\d+$');
final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// POST /api/v1/auth/register
///
/// Public. Self-registers a student and returns a JWT (instant login).
/// Accepts JSON or multipart/form-data (with an optional `photo` file).
/// Fields: identifier (matric), name, email, password.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return _err(HttpStatus.methodNotAllowed, 'METHOD_NOT_ALLOWED',
        'Only POST method is allowed for this endpoint.');
  }

  String identifier = '';
  String name = '';
  String email = '';
  String password = '';
  Uint8List? photoBytes;
  String photoMime = 'application/octet-stream';

  final contentType = context.request.headers['content-type'] ?? '';
  if (contentType.contains('multipart/form-data')) {
    final boundary = MediaType.parse(contentType).parameters['boundary'];
    if (boundary == null) {
      return _err(HttpStatus.badRequest, 'INVALID_REQUEST',
          'Missing multipart boundary.');
    }
    final chunks = <List<int>>[];
    await for (final chunk in context.request.bytes()) {
      chunks.add(chunk);
    }
    final bodyBytes = chunks.fold<List<int>>([], (p, c) => p..addAll(c));
    for (final part in parseMultipart(bodyBytes, boundary)) {
      final field = multipartFieldName(part.headers['content-disposition'] ?? '');
      switch (field) {
        case 'identifier':
          identifier = utf8.decode(part.body).trim();
        case 'name':
          name = utf8.decode(part.body).trim();
        case 'email':
          email = utf8.decode(part.body).trim();
        case 'password':
          password = utf8.decode(part.body);
        case 'photo':
          photoBytes = Uint8List.fromList(part.body);
          photoMime = part.headers['content-type'] ?? photoMime;
      }
    }
  } else {
    try {
      final body = await context.request.json() as Map<String, dynamic>;
      identifier = (body['identifier'] as String?)?.trim() ?? '';
      name = (body['name'] as String?)?.trim() ?? '';
      email = (body['email'] as String?)?.trim() ?? '';
      password = (body['password'] as String?) ?? '';
    } catch (_) {
      return _err(HttpStatus.badRequest, 'INVALID_REQUEST',
          'Request must be multipart/form-data or valid JSON.');
    }
  }

  // Validation
  if (!_matricPattern.hasMatch(identifier)) {
    return _err(HttpStatus.badRequest, 'VALIDATION_ERROR',
        'Matric number must be a letter followed by digits (e.g. A123456).');
  }
  if (name.isEmpty || name.length > 200) {
    return _err(HttpStatus.badRequest, 'VALIDATION_ERROR',
        'Name is required (max 200 characters).');
  }
  if (!_emailPattern.hasMatch(email)) {
    return _err(HttpStatus.badRequest, 'VALIDATION_ERROR',
        'A valid email address is required.');
  }
  if (password.length < 8) {
    return _err(HttpStatus.badRequest, 'VALIDATION_ERROR',
        'Password must be at least 8 characters.');
  }

  try {
    String? photoKey;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      photoKey = await ImageStorageService().upload(photoBytes, photoMime);
    }

    final result = await AuthService().register(
      identifier: identifier,
      name: name,
      password: password,
      email: email,
      photoKey: photoKey,
    );

    return Response.json(
      statusCode: HttpStatus.created,
      body: {
        'data': {'token': result.token, 'user': result.user},
        'meta': null,
      },
    );
  } on ImageStorageException catch (e) {
    return _err(HttpStatus.badRequest, e.code, e.message);
  } on AuthException catch (e) {
    final status = e.code == 'IDENTIFIER_TAKEN'
        ? HttpStatus.conflict
        : HttpStatus.badRequest;
    return _err(status, e.code, e.message);
  } catch (_) {
    return _err(HttpStatus.internalServerError, 'INTERNAL_ERROR',
        'An unexpected error occurred.');
  }
}

Response _err(int status, String code, String message) => Response.json(
      statusCode: status,
      body: {
        'error': {'code': code, 'message': message},
      },
    );
