import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/dashboard/data/module_registry.dart';

/// ModuleGrid renders `moduleRegistry` sorted alphabetically by label
/// (case-insensitive). These tests lock the data + ordering contract without
/// rendering the tiles (whose badge providers hit the network).
void main() {
  test('registry contains the Emergency module', () {
    expect(
      moduleRegistry.any((e) => e.routePath == '/emergency'),
      isTrue,
    );
  });

  test('valid entries sort alphabetically by label', () {
    // Mirrors the comparator in ModuleGrid.build.
    final labels = moduleRegistry
        .where((e) => e.isValid)
        .map((e) => e.label)
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    expect(labels, [
      'Accommodation',
      'Bookings',
      'Complaints',
      'Directory',
      'Emergency',
    ]);
  });
}
