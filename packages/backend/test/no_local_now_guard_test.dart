import 'dart:io';
import 'package:test/test.dart';

void main() {
  test('services never call DateTime.now() without .toUtc()', () {
    final dir = Directory('lib/services');
    final offenders = <String>[];
    // Matches DateTime.now() NOT immediately followed by .toUtc() and NOT
    // wrapped in toMyt(...), which normalises to UTC internally.
    final bad = RegExp(r'(?<!toMyt\()DateTime\.now\(\)(?!\.toUtc\(\))');
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (bad.hasMatch(lines[i])) {
          offenders.add('${f.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
