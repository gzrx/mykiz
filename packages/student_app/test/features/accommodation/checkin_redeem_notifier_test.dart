import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_core/shared_core.dart';
import 'package:student_app/features/accommodation/application/accommodation_provider.dart';

class _MockApi extends Mock implements MyKizApiClient {}

AccommodationApplication _app(String status) => AccommodationApplication(
      id: '11111111-1111-1111-1111-111111111111',
      studentId: '22222222-2222-2222-2222-222222222222',
      roomType: 'single',
      status: status,
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
    );

void main() {
  late _MockApi api;
  setUp(() => api = _MockApi());

  test('success sets isSuccess', () async {
    when(() => api.redeemCheckinToken(token: 'tok'))
        .thenAnswer((_) async => _app('checked_in'));
    final n = CheckinRedeemNotifier(api);
    await n.redeem('tok');
    expect(n.state.isSuccess, isTrue);
    expect(n.state.errorMessage, isNull);
  });

  test('expired/used token maps to friendly message', () async {
    when(() => api.redeemCheckinToken(token: 'tok')).thenThrow(
      const ValidationException(
          code: 'INVALID_TRANSITION',
          message: 'This code has expired or was already used.'),
    );
    final n = CheckinRedeemNotifier(api);
    await n.redeem('tok');
    expect(n.state.isSuccess, isFalse);
    expect(n.state.errorMessage, contains('expired'));
  });

  test('forbidden token maps to ownership message', () async {
    when(() => api.redeemCheckinToken(token: 'tok')).thenThrow(
      const ForbiddenException(code: 'FORBIDDEN', message: 'not yours'),
    );
    final n = CheckinRedeemNotifier(api);
    await n.redeem('tok');
    expect(n.state.errorMessage, contains('your application'));
  });
}
