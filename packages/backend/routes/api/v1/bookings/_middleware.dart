import 'dart:io';

import 'package:backend/models/user_payload.dart';
import 'package:dart_frog/dart_frog.dart';

/// Middleware for /api/v1/bookings/* — student role guard.
///
/// The `checkin-tokens` subtree is exempt: those endpoints enforce their own
/// roles (admin mints/polls a token; the student redeems it), so a blanket
/// student guard here would 403 the admin QR flow.
Handler middleware(Handler handler) {
  return (context) async {
    final path = context.request.uri.path;
    if (path.contains('/bookings/checkin-tokens')) {
      return handler(context);
    }

    final user = context.read<UserPayload>();

    if (user.role != 'student') {
      return Response.json(
        statusCode: HttpStatus.forbidden,
        body: {
          'error': {
            'code': 'FORBIDDEN',
            'message': 'Only students can access booking endpoints.',
          },
        },
      );
    }

    return handler(context);
  };
}
