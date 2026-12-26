import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/dashboard/data/module_registry.dart';

void main() {
  test('every registry entry has a non-empty subtitle', () {
    for (final e in moduleRegistry) {
      expect(e.subtitle.trim(), isNotEmpty, reason: '${e.label} needs a subtitle');
    }
  });

  test('registry no longer contains the Announcements tile', () {
    expect(
      moduleRegistry.any((e) => e.routePath == '/announcements'),
      isFalse,
    );
  });
}
