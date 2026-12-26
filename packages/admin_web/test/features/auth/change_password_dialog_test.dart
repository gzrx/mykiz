import 'package:admin_web/features/auth/data/auth_repository.dart';
import 'package:admin_web/features/auth/presentation/change_password_dialog.dart';
import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
      child: const MaterialApp(
        home: Scaffold(body: ChangePasswordDialog()),
      ),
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
  testWidgets('submit disabled until valid', (tester) async {
    await tester.pumpWidget(_host(_FakeApiClient()));

    final button = find.widgetWithText(ElevatedButton, 'Change password');
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);

    await _fill(tester,
        current: 'oldpass12', next: 'brandnew123', confirm: 'brandnew123');
    expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);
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
