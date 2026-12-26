// Tests for Task 6: accommodation payment flow client methods.
//
// Covers:
//   - getMyFees() parses the {data: {fees: [...]}} envelope into List<Fee>.
//   - submitAccommodationApplication() sends roomType/tenancyStart/tenancyEnd
//     as ISO strings and parses {data: {application, depositFeeId}}.
//   - createFeeCheckout() parses {data: {url: ...}} into the checkout URL.

import 'package:api_client/api_client.dart';
import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class MockDio extends Mock implements Dio {}

class MockBaseOptions extends Mock implements BaseOptions {}

class FakeRequestOptions extends Fake implements RequestOptions {}

void main() {
  late MockDio mockDio;
  late MyKizApiClient client;

  setUpAll(() {
    registerFallbackValue(FakeRequestOptions());
  });

  setUp(() {
    mockDio = MockDio();
    final mockOptions = MockBaseOptions();
    when(() => mockDio.options).thenReturn(mockOptions);
    when(() => mockOptions.headers).thenReturn(<String, dynamic>{});
    client = MyKizApiClient(baseUrl: 'http://localhost:8080', dio: mockDio);
  });

  group('getMyFees', () {
    test('parses {data: {fees: [...]}} into a List<Fee>', () async {
      when(() => mockDio.get<Map<String, dynamic>>('/api/v1/accommodation/fees'))
          .thenAnswer((_) async => Response(
                data: {
                  'data': {
                    'fees': [
                      {
                        'id': 'fee-1',
                        'applicationId': 'app-1',
                        'studentId': 'student-1',
                        'kind': 'deposit',
                        'amount': 500.0,
                        'currency': 'MYR',
                        'status': 'unpaid',
                        'createdAt': '2026-01-01T00:00:00.000Z',
                      },
                      {
                        'id': 'fee-2',
                        'applicationId': 'app-1',
                        'studentId': 'student-1',
                        'kind': 'monthly_rent',
                        'periodMonth': '2026-02-01T00:00:00.000Z',
                        'amount': 300.0,
                        'currency': 'MYR',
                        'status': 'paid',
                        'paidAt': '2026-02-02T00:00:00.000Z',
                        'createdAt': '2026-01-15T00:00:00.000Z',
                      },
                    ],
                  },
                },
                statusCode: 200,
                requestOptions:
                    RequestOptions(path: '/api/v1/accommodation/fees'),
              ));

      final fees = await client.getMyFees();

      expect(fees, hasLength(2));
      expect(fees[0].id, 'fee-1');
      expect(fees[0].kind, 'deposit');
      expect(fees[0].status, 'unpaid');
      expect(fees[1].id, 'fee-2');
      expect(fees[1].status, 'paid');
    });
  });

  group('getApplicationFees', () {
    test('parses {data: {fees: [...]}} for an application into a List<Fee>',
        () async {
      when(() => mockDio.get<Map<String, dynamic>>(
            '/api/v1/accommodation/applications/app-1/fees',
          )).thenAnswer((_) async => Response(
            data: {
              'data': {
                'fees': [
                  {
                    'id': 'fee-1',
                    'applicationId': 'app-1',
                    'studentId': 'student-1',
                    'kind': 'deposit',
                    'amount': 500.0,
                    'currency': 'MYR',
                    'status': 'refunded',
                    'refundedAt': '2026-02-05T00:00:00.000Z',
                    'createdAt': '2026-01-01T00:00:00.000Z',
                  },
                ],
              },
            },
            statusCode: 200,
            requestOptions: RequestOptions(
                path: '/api/v1/accommodation/applications/app-1/fees'),
          ));

      final fees = await client.getApplicationFees('app-1');

      expect(fees, hasLength(1));
      expect(fees[0].id, 'fee-1');
      expect(fees[0].applicationId, 'app-1');
      expect(fees[0].status, 'refunded');
    });
  });

  group('createFeeCheckout', () {
    test('POSTs to /fees/:id/checkout and returns the redirect url', () async {
      when(() => mockDio.post<Map<String, dynamic>>(
            '/api/v1/accommodation/fees/fee-1/checkout',
          )).thenAnswer((_) async => Response(
            data: {
              'data': {'url': 'https://checkout.stripe.com/session/abc'},
            },
            statusCode: 200,
            requestOptions: RequestOptions(
                path: '/api/v1/accommodation/fees/fee-1/checkout'),
          ));

      final url = await client.createFeeCheckout('fee-1');

      expect(url, 'https://checkout.stripe.com/session/abc');
    });
  });

  group('submitAccommodationApplication', () {
    test('sends roomType/tenancyStart/tenancyEnd as ISO strings and parses '
        'the application + depositFeeId envelope', () async {
      Map<String, dynamic>? capturedBody;
      when(() => mockDio.post<Map<String, dynamic>>(
            '/api/v1/accommodation/applications',
            data: any(named: 'data'),
          )).thenAnswer((invocation) async {
        capturedBody =
            invocation.namedArguments[#data] as Map<String, dynamic>;
        return Response(
          data: {
            'data': {
              'application': {
                'id': 'app-1',
                'studentId': 'student-1',
                'roomType': 'single',
                'status': 'submitted',
                'tenancyStart': '2026-03-01T00:00:00.000Z',
                'tenancyEnd': '2026-06-30T00:00:00.000Z',
                'createdAt': '2026-01-01T00:00:00.000Z',
                'updatedAt': '2026-01-01T00:00:00.000Z',
              },
              'depositFeeId': 'fee-1',
            },
          },
          statusCode: 201,
          requestOptions: RequestOptions(
              path: '/api/v1/accommodation/applications'),
        );
      });

      final result = await client.submitAccommodationApplication(
        roomType: 'single',
        tenancyStart: DateTime.utc(2026, 3, 1),
        tenancyEnd: DateTime.utc(2026, 6, 30),
      );

      expect(capturedBody, isNotNull);
      expect(capturedBody!['roomType'], 'single');
      expect(capturedBody!['tenancyStart'], isA<String>());
      expect(capturedBody!['tenancyEnd'], isA<String>());

      expect(result.application.id, 'app-1');
      expect(result.application.roomType, 'single');
      expect(result.depositFeeId, 'fee-1');
    });
  });
}
