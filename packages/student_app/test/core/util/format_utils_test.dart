// test/core/util/format_utils_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/util/format_utils.dart';

void main() {
  group('initialsFrom', () {
    test('two tokens → two uppercase initials', () {
      expect(initialsFrom('Alice Johnson'), 'AJ');
      expect(initialsFrom('alice johnson'), 'AJ');
      expect(initialsFrom('  Alice   Johnson  '), 'AJ');
    });
    test('single token → one initial', () {
      expect(initialsFrom('Alice'), 'A');
    });
    test('null or blank → S', () {
      expect(initialsFrom(null), 'S');
      expect(initialsFrom(''), 'S');
      expect(initialsFrom('   '), 'S');
    });
  });

  group('formatMastheadDate', () {
    test('formats weekday, day, month', () {
      expect(formatMastheadDate(DateTime(2024, 1, 1)), 'Mon · 1 Jan');
      expect(formatMastheadDate(DateTime(2024, 12, 25)), 'Wed · 25 Dec');
    });
  });

  group('formatLongDate', () {
    test('formats day, month, year', () {
      expect(formatLongDate(DateTime(2024, 1, 1)), '1 Jan 2024');
      expect(formatLongDate(DateTime(2026, 7, 2)), '2 Jul 2026');
    });
  });
}
