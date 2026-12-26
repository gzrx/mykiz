import 'dart:io';

import 'package:dart_frog/dart_frog.dart';

/// /api/v1/accommodation/stripe/return route handler.
///
/// - GET: Landing page shown after a Stripe hosted checkout redirect.
///   Publicly reachable (exempted from JWT auth in `_middleware.dart`) since
///   the browser navigating here has no bearer token.
Future<Response> onRequest(RequestContext context) async {
  switch (context.request.method) {
    case HttpMethod.get:
      return _returnPage(context);
    default:
      return Response.json(
        statusCode: HttpStatus.methodNotAllowed,
        body: {
          'error': {
            'code': 'METHOD_NOT_ALLOWED',
            'message': 'Only GET method is allowed for this endpoint.',
          },
        },
      );
  }
}

/// GET /api/v1/accommodation/stripe/return?status=success|cancelled
Future<Response> _returnPage(RequestContext context) async {
  final status = context.request.uri.queryParameters['status'] ?? 'unknown';
  final success = status == 'success';

  final heading = success ? 'Payment Successful' : 'Payment Cancelled';
  final message = success
      ? 'Your payment has been received. You can now return to the MyKIZ '
          'app to see the updated status.'
      : 'Your payment was cancelled or did not complete. You can return to '
          'the MyKIZ app to try again.';

  final html = '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>MyKIZ — $heading</title>
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: #f5f5f5;
      display: flex;
      align-items: center;
      justify-content: center;
      min-height: 100vh;
      margin: 0;
    }
    .card {
      background: #fff;
      border-radius: 12px;
      box-shadow: 0 2px 12px rgba(0, 0, 0, 0.08);
      padding: 32px 40px;
      max-width: 420px;
      text-align: center;
    }
    h1 {
      font-size: 20px;
      color: ${success ? '#1a7f37' : '#b42318'};
      margin-bottom: 12px;
    }
    p {
      color: #444;
      line-height: 1.5;
    }
  </style>
</head>
<body>
  <div class="card">
    <h1>$heading</h1>
    <p>$message</p>
    <p>You can close this window and return to the MyKIZ app.</p>
  </div>
</body>
</html>
''';

  return Response(
    body: html,
    headers: {'content-type': 'text/html; charset=utf-8'},
  );
}
