import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/complaint_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// /api/v1/complaints/:id/events route handler.
///
/// - GET: Return the complaint's audit trail. Admins may read any complaint's
///   trail; students only their own (ownership enforced via getById).
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.get) {
    return Response.json(
      statusCode: HttpStatus.methodNotAllowed,
      body: {
        'error': {
          'code': 'METHOD_NOT_ALLOWED',
          'message': 'Only GET is allowed for this endpoint.',
        },
      },
    );
  }

  try {
    final user = context.read<UserPayload>();
    final service = ComplaintService();

    // Enforces ownership/existence: throws NOT_FOUND for a student reading
    // someone else's complaint, or a missing complaint.
    await service.getById(
      id,
      requesterId: user.id,
      requesterRole: user.role,
    );

    final events = await service.listEvents(id);
    return ApiResponse.success(
      data: events.map((e) => e.toJson()).toList(),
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
