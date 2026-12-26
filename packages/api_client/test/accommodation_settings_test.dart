import 'package:api_client/api_client.dart';
import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class MockDio extends Mock implements Dio {}

class MockBaseOptions extends Mock implements BaseOptions {}

void main() {
  late MockDio dio;
  late MyKizApiClient client;

  setUp(() {
    dio = MockDio();
    final opts = MockBaseOptions();
    when(() => dio.options).thenReturn(opts);
    when(() => opts.headers).thenReturn(<String, dynamic>{});
    client = MyKizApiClient(baseUrl: 'http://x', dio: dio);
  });

  Response<Map<String, dynamic>> resp(Map<String, dynamic> body) => Response(
        data: body,
        requestOptions: RequestOptions(path: '/'),
        statusCode: 200,
      );

  test('getAccommodationSettings parses the settings payload', () async {
    when(() => dio.get<Map<String, dynamic>>('/api/v1/accommodation/settings'))
        .thenAnswer(
      (_) async => resp({
        'data': {'applications_open': true},
      }),
    );

    final settings = await client.getAccommodationSettings();

    expect(settings['applications_open'], isTrue);
  });

  test('getAccommodationSettings reflects a closed window', () async {
    when(() => dio.get<Map<String, dynamic>>('/api/v1/accommodation/settings'))
        .thenAnswer(
      (_) async => resp({
        'data': {'applications_open': false},
      }),
    );

    final settings = await client.getAccommodationSettings();

    expect(settings['applications_open'], isFalse);
  });
}
