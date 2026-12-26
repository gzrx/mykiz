import 'package:admin_web/core/util/format_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('initialsFrom', () {
    test('two-word name returns first letter of each word', () {
      expect(initialsFrom('Jane Doe'), 'JD');
    });

    test('single-word name returns first letter only', () {
      expect(initialsFrom('Admin'), 'A');
    });

    test('null name falls back to S', () {
      expect(initialsFrom(null), 'S');
    });

    test('empty/whitespace name falls back to S', () {
      expect(initialsFrom('   '), 'S');
    });

    test('lowercase name is uppercased', () {
      expect(initialsFrom('jane doe'), 'JD');
    });
  });
}
