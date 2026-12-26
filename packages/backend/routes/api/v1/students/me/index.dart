import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:backend/helpers/multipart_helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/image_storage_service.dart';
import 'package:backend/services/student_service.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:http_parser/http_parser.dart';

/// /api/v1/students/me — the caller's own student profile.
///
/// - GET: returns full profile (identity + personal + studies + derived
///   accommodation).
/// - PATCH: updates own profile (JSON or multipart with optional `photo`).
Future<Response> onRequest(RequestContext context) async {
  final user = context.read<UserPayload>();
  if (!user.isStudent) {
    return _err(HttpStatus.forbidden, 'FORBIDDEN',
        'Only students have a student profile.');
  }

  switch (context.request.method) {
    case HttpMethod.get:
      return _get(user.id);
    case HttpMethod.patch:
      return _patch(context, user.id);
    default:
      return _err(HttpStatus.methodNotAllowed, 'METHOD_NOT_ALLOWED',
          'Only GET and PATCH methods are allowed.');
  }
}

Future<Response> _get(String userId) async {
  try {
    final profile = await StudentService().getProfile(userId);
    return _ok(profile);
  } on StudentException catch (e) {
    return _err(e.statusCode, e.code, e.message);
  } catch (_) {
    return _err(HttpStatus.internalServerError, 'INTERNAL_ERROR',
        'An unexpected error occurred.');
  }
}

// String fields that pass straight through to updateProfile.
const _stringFields = {
  'name',
  'email',
  'phone',
  'nationality',
  'idDocument',
  'idDocumentType',
  'programme',
  'faculty',
  'studyLevel',
};
const _intFields = {'studyYear', 'studySemester'};

Future<Response> _patch(RequestContext context, String userId) async {
  final fields = <String, dynamic>{};
  Uint8List? photoBytes;
  String photoMime = 'application/octet-stream';

  final contentType = context.request.headers['content-type'] ?? '';
  try {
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
        final field =
            multipartFieldName(part.headers['content-disposition'] ?? '');
        if (field == null) continue;
        if (field == 'photo') {
          photoBytes = Uint8List.fromList(part.body);
          photoMime = part.headers['content-type'] ?? photoMime;
        } else if (_stringFields.contains(field)) {
          fields[field] = utf8.decode(part.body);
        } else if (_intFields.contains(field)) {
          final v = utf8.decode(part.body).trim();
          fields[field] = v.isEmpty ? null : int.tryParse(v);
        }
      }
    } else {
      final body = await context.request.json() as Map<String, dynamic>;
      for (final key in [..._stringFields, ..._intFields]) {
        if (body.containsKey(key)) fields[key] = body[key];
      }
    }
  } catch (_) {
    return _err(HttpStatus.badRequest, 'INVALID_REQUEST',
        'Request must be multipart/form-data or valid JSON.');
  }

  try {
    if (photoBytes != null && photoBytes.isNotEmpty) {
      fields['photoKey'] = await ImageStorageService().upload(photoBytes, photoMime);
    }
    final profile = await StudentService().updateProfile(userId, fields);
    return _ok(profile);
  } on ImageStorageException catch (e) {
    return _err(HttpStatus.badRequest, e.code, e.message);
  } on StudentException catch (e) {
    return _err(e.statusCode, e.code, e.message);
  } catch (_) {
    return _err(HttpStatus.internalServerError, 'INTERNAL_ERROR',
        'An unexpected error occurred.');
  }
}

Response _ok(Object? data) =>
    Response.json(body: {'data': data, 'meta': null});

Response _err(int status, String code, String message) => Response.json(
      statusCode: status,
      body: {
        'error': {'code': code, 'message': message},
      },
    );
