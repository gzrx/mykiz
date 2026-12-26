// test/core/router/profile_route_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/router/app_router.dart';
import 'package:student_app/features/auth/application/auth_provider.dart';

void main() {
  test('profile route constant', () {
    expect(AppRoutes.profile, '/profile');
  });

  test('unauthenticated visit to /profile redirects to login', () {
    expect(computeRedirect(AuthStatus.unauthenticated, '/profile'), '/login');
  });

  test('authenticated visit to /profile is allowed', () {
    expect(computeRedirect(AuthStatus.authenticated, '/profile'), isNull);
  });
}
