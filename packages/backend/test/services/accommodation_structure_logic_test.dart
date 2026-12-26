import 'package:backend/services/accommodation_structure_logic.dart';
import 'package:test/test.dart';

void main() {
  group('bedLabelsForRoomType', () {
    test('single -> [A]', () {
      expect(bedLabelsForRoomType('single'), ['A']);
    });
    test('twin_sharing -> [A, B]', () {
      expect(bedLabelsForRoomType('twin_sharing'), ['A', 'B']);
    });
    test('unknown throws', () {
      expect(() => bedLabelsForRoomType('triple'), throwsArgumentError);
    });
  });

  group('reconcileBeds', () {
    test('single -> twin creates B when absent', () {
      final r = reconcileBeds(
        newRoomType: 'twin_sharing',
        activeLabels: {'A'},
        inactiveLabels: {},
      );
      expect(r.toCreate, {'B'});
      expect(r.toActivate, isEmpty);
      expect(r.toDeactivate, isEmpty);
    });

    test('single -> twin reactivates a soft-deactivated B', () {
      final r = reconcileBeds(
        newRoomType: 'twin_sharing',
        activeLabels: {'A'},
        inactiveLabels: {'B'},
      );
      expect(r.toCreate, isEmpty);
      expect(r.toActivate, {'B'});
      expect(r.toDeactivate, isEmpty);
    });

    test('twin -> single deactivates B, never deletes', () {
      final r = reconcileBeds(
        newRoomType: 'single',
        activeLabels: {'A', 'B'},
        inactiveLabels: {},
      );
      expect(r.toDeactivate, {'B'});
      expect(r.toCreate, isEmpty);
      expect(r.toActivate, isEmpty);
    });

    test('no-op when already matching', () {
      final r = reconcileBeds(
        newRoomType: 'single',
        activeLabels: {'A'},
        inactiveLabels: {},
      );
      expect(r.toCreate, isEmpty);
      expect(r.toActivate, isEmpty);
      expect(r.toDeactivate, isEmpty);
    });
  });
}
