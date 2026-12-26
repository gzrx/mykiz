import 'dart:io';
import 'package:test/test.dart';

void main() {
  final src = File('lib/services/booking_service.dart').readAsStringSync();

  test('listActiveBookings JOINs facilities + facility_slot_configs', () {
    final idx = src.indexOf('listActiveBookings');
    final snippet = src.substring(idx, idx + 900);
    expect(snippet.contains('facility_slot_configs'), isTrue,
        reason: 'listActiveBookings must join slot configs for slot times');
    expect(snippet.contains('fsc.start_time'), isTrue);
  });

  test('listBookingHistory JOINs facilities + facility_slot_configs', () {
    final idx = src.indexOf('listBookingHistory');
    final snippet = src.substring(idx, idx + 1000);
    expect(snippet.contains('facility_slot_configs'), isTrue,
        reason: 'listBookingHistory must join slot configs for slot times');
    expect(snippet.contains('fsc.start_time'), isTrue);
  });
}
