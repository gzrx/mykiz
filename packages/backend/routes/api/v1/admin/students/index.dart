import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/services/student_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// GET /api/v1/admin/students
///
/// Paginated, filterable student directory. Admin only (enforced by
/// _middleware). Query params: search, residency (resident|not_resident),
/// studyLevel, page, limit.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return ApiResponse.error(
      statusCode: HttpStatus.methodNotAllowed,
      code: 'METHOD_NOT_ALLOWED',
      message: 'Only GET method is allowed.',
    );
  }
  try {
    final pagination = parsePagination(context);
    final query = context.request.uri.queryParameters;

    final result = await StudentService().listStudents(
      search: query['search'],
      residency: query['residency'],
      studyLevel: query['studyLevel'],
      page: pagination.page,
      limit: pagination.limit,
    );

    return ApiResponse.success(
      data: result.rows,
      meta: buildPaginationMeta(
        currentPage: pagination.page,
        limit: pagination.limit,
        totalItems: result.totalItems,
      ),
    );
  } on InvalidRequestException catch (e) {
    return ApiResponse.error(
      statusCode: e.statusCode,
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
