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

  test('approveApplication posts roomId and parses the application', () async {
    Map<String, dynamic>? capturedBody;
    when(() => dio.post<Map<String, dynamic>>(
          '/api/v1/accommodation/applications/app-1/approve',
          data: any(named: 'data'),
        )).thenAnswer((inv) async {
      capturedBody = inv.namedArguments[#data] as Map<String, dynamic>;
      return resp({
        'data': {
          'id': 'app-1',
          'studentId': 's-1',
          'roomType': 'twin_sharing',
          'status': 'approved',
          'assignedRoomNumber': 'A-104',
          'createdAt': '2026-07-05T00:00:00.000Z',
          'updatedAt': '2026-07-05T00:00:00.000Z',
        },
      });
    });

    final app = await client.approveApplication('app-1', roomId: 'room-1');

    expect(capturedBody!['roomId'], 'room-1');
    expect(capturedBody!.containsKey('bedId'), isFalse);
    expect(app.status, 'approved');
  });
}
