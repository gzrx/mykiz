import 'dart:io';

import 'package:backend/services/student_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// GET /api/v1/reference/faculties
///
/// Returns all faculties, each with their nested programmes. Any authenticated
/// user. Drives the faculty -> programme dependent dropdowns.
Future<Response> onRequest(RequestContext context) async {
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
    final faculties = await StudentService().listFaculties();
    return Response.json(body: {'data': faculties, 'meta': null});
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
