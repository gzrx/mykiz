import 'package:shared_core/shared_core.dart';
import 'package:test/test.dart';

void main() {
  test('monthly rate + sen by room type', () {
    expect(RoomPricing.monthlyRate('single'), 680.0);
    expect(RoomPricing.monthlyRate('twin_sharing'), 490.0);
    expect(RoomPricing.monthlyRateSen('single'), 68000);
    expect(RoomPricing.monthlyRateSen('twin_sharing'), 49000);
    expect(RoomPricing.label('twin_sharing'), 'Double Room');
    expect(RoomPricing.label('single'), 'Single Room');
  });
}
