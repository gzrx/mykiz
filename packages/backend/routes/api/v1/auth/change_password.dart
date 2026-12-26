import 'dart:io';

import 'package:backend/models/user_payload.dart';
import 'package:backend/services/auth_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// POST /api/v1/auth/change-password
///
/// Authenticated. Verifies the caller's current password and sets a new one.
/// Body: `{ "oldPassword": "...", "newPassword": "..." }`.
/// Wrong current password → 403 INVALID_CREDENTIALS (so the client's global
/// 401→logout handler is not triggered mid-session). Weak/reused/missing new
/// → 400 VALIDATION_ERROR. Success → 200 { "data": { "success": true } }.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return _err(HttpStatus.methodNotAllowed, 'METHOD_NOT_ALLOWED',
        'Only POST method is allowed for this endpoint.');
  }

  final Map<String, dynamic> body;
  try {
    body = await context.request.json() as Map<String, dynamic>;
  } catch (_) {
    return _err(HttpStatus.badRequest, 'INVALID_REQUEST',
        'Request body must be valid JSON.');
  }

  final oldPassword = body['oldPassword'] as String?;
  final newPassword = body['newPassword'] as String?;
  if (oldPassword == null ||
      oldPassword.isEmpty ||
      newPassword == null ||
      newPassword.isEmpty) {
    return _err(HttpStatus.badRequest, 'VALIDATION_ERROR',
        'Both oldPassword and newPassword are required.');
  }

  final user = context.read<UserPayload>();

  try {
    await AuthService().changePassword(
      userId: user.id,
      oldPassword: oldPassword,
      newPassword: newPassword,
    );
    return Response.json(body: {
      'data': {'success': true},
      'meta': null,
    });
  } on AuthException catch (e) {
    final status = e.code == 'INVALID_CREDENTIALS'
        ? HttpStatus.forbidden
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
