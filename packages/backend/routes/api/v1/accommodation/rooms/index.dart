import 'dart:io';

import 'package:backend/helpers/helpers.dart';
import 'package:backend/models/user_payload.dart';
import 'package:backend/services/accommodation_exception.dart';
import 'package:backend/services/accommodation_service.dart';
import 'package:dart_frog/dart_frog.dart';

/// GET  /api/v1/accommodation/rooms?blockId=&includeInactive=  — list
/// POST /api/v1/accommodation/rooms  — create room + auto beds (admin only)
Future<Response> onRequest(RequestContext context) async {
  switch (context.request.method) {
    case HttpMethod.get:
      return _list(context);
    case HttpMethod.post:
      return _create(context);
    default:
      return ApiResponse.error(
        statusCode: HttpStatus.methodNotAllowed,
        code: 'METHOD_NOT_ALLOWED',
        message: 'Only GET and POST are allowed.',
      );
  }
}

Future<Response> _list(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();
    final q = context.request.uri.queryParameters;
    final includeInactive = user.isAdmin && q['includeInactive'] == 'true';
    final rooms = await AccommodationService().listRooms(
      blockId: q['blockId'],
      roomType: q['roomType'],
      includeInactive: includeInactive,
    );
    return ApiResponse.success(data: rooms.map((r) => r.toJson()).toList());
  } on AccommodationException catch (e) {
    return ApiResponse.error(
        statusCode: e.statusCode, code: e.code, message: e.message);
  } catch (_) {
    return ApiResponse.error(
      statusCode: HttpStatus.internalServerError,
      code: 'INTERNAL_ERROR',
      message: 'An unexpected error occurred.',
    );
  }
}

Future<Response> _create(RequestContext context) async {
  try {
    final user = context.read<UserPayload>();
    if (!user.isAdmin) {
      return ApiResponse.error(
        statusCode: HttpStatus.forbidden,
        code: 'FORBIDDEN',
        message: 'Only admins can create rooms.',
      );
    }
    final body = await parseJsonBody(context);
    final blockId = body['blockId'] as String?;
    final roomNumber = body['roomNumber'] as String?;
    final roomType = body['roomType'] as String?;
    if (blockId == null || roomNumber == null || roomType == null) {
      return ApiResponse.error(
        statusCode: HttpStatus.badRequest,
        code: 'VALIDATION_ERROR',
        message: 'blockId, roomNumber, and roomType are required.',
      );
    }
    final room = await AccommodationService().createRoom(
      blockId: blockId,
      roomNumber: roomNumber,
      roomType: roomType,
    );
    return ApiResponse.success(data: room.toJson());
  } on AccommodationException catch (e) {
    return ApiResponse.error(
        statusCode: e.statusCode, code: e.code, message: e.message);
  } catch (_) {
    return ApiResponse.error(
      statusCode: HttpStatus.internalServerError,
      code: 'INTERNAL_ERROR',
      message: 'An unexpected error occurred.',
    );
  }
}
