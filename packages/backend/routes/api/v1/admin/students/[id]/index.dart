import 'dart:io';

import 'package:backend/services/student_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// GET /api/v1/admin/students/:id
///
/// Full profile + derived accommodation for one student. Admin only
/// (enforced by _middleware).
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.get) {
    return Response.json(
      statusCode: HttpStatus.methodNotAllowed,
      body: {
        'error': {
          'code': 'METHOD_NOT_ALLOWED',
          'message': 'Only GET method is allowed.',
        },
      },
    );
  }
  try {
    final profile = await StudentService().getStudentDetail(id);
    return Response.json(body: {'data': profile, 'meta': null});
  } on StudentException catch (e) {
    return Response.json(
      statusCode: e.statusCode,
      body: {
        'error': {'code': e.code, 'message': e.message},
      },
    );
  } catch (_) {
    return Response.json(
      statusCode: HttpStatus.internalServerError,
      body: {
        'error': {
          'code': 'INTERNAL_ERROR',
          'message': 'An unexpected error occurred.',
        },
      },
    );
  }
}
