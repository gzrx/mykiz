// Property: facility input is valid IFF name is non-blank, capacity > 0,
// and approvalMode in {auto, manual}.
import 'package:backend/services/booking_service.dart';
import 'package:test/test.dart';

void main() {
  group('validateFacilityInput', () {
    test('accepts a well-formed facility', () {
      expect(
        validateFacilityInput(name: 'Court A', capacity: 4, approvalMode: 'auto')
            .error,
        isNull,
      );
    });

    test('rejects blank name', () {
      expect(
        validateFacilityInput(name: '  ', capacity: 4, approvalMode: 'auto')
            .error,
        isNotNull,
      );
    });

    test('rejects non-positive capacity', () {
      expect(
        validateFacilityInput(name: 'Court A', capacity: 0, approvalMode: 'auto')
            .error,
        isNotNull,
      );
    });

    test('rejects unknown approval mode', () {
      expect(
        validateFacilityInput(name: 'Court A', capacity: 4, approvalMode: 'x')
            .error,
        isNotNull,
      );
    });
  });
}
