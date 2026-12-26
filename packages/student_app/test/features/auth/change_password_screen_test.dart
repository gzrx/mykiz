import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/auth/application/auth_provider.dart';
import 'package:student_app/features/auth/presentation/change_password_screen.dart';

class _FakeApiClient extends Fake implements MyKizApiClient {
  Object? throwError;
  int calls = 0;
  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    calls++;
    if (throwError != null) throw throwError!;
  }
}

Widget _host(_FakeApiClient api) => ProviderScope(
      overrides: [apiClientProvider.overrideWithValue(api)],
      child: const MaterialApp(home: ChangePasswordScreen()),
    );

Future<void> _fill(WidgetTester tester,
    {required String current,
    required String next,
    required String confirm}) async {
  await tester.enterText(find.byKey(const Key('cp-current')), current);
  await tester.enterText(find.byKey(const Key('cp-new')), next);
  await tester.enterText(find.byKey(const Key('cp-confirm')), confirm);
  await tester.pump();
}

void main() {
  testWidgets('submit disabled until form is valid', (tester) async {
    final api = _FakeApiClient();
    await tester.pumpWidget(_host(api));

    final button = find.widgetWithText(ElevatedButton, 'Change password');
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);

    await _fill(tester,
        current: 'oldpass12', next: 'brandnew123', confirm: 'brandnew123');
    expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);
  });

  testWidgets('mismatched confirm shows error and blocks submit',
      (tester) async {
    final api = _FakeApiClient();
    await tester.pumpWidget(_host(api));

    await _fill(tester,
        current: 'oldpass12', next: 'brandnew123', confirm: 'nope');
    final button = find.widgetWithText(ElevatedButton, 'Change password');
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
    expect(find.text("Passwords don't match"), findsOneWidget);
  });

  testWidgets('wrong current password surfaces inline error', (tester) async {
    final api = _FakeApiClient()
      ..throwError = const ForbiddenException(
          code: 'INVALID_CREDENTIALS',
          message: 'The current password is incorrect.');
    await tester.pumpWidget(_host(api));

    await _fill(tester,
        current: 'wrongpass', next: 'brandnew123', confirm: 'brandnew123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Change password'));
    await tester.pumpAndSettle();

    expect(api.calls, 1);
    expect(find.text('Current password is incorrect.'), findsOneWidget);
  });
}
