// An asset the code reads but pubspec never declares is not a build error: the
// build succeeds, the file is simply not in the bundle, and the screen that
// needs it fails at runtime on the phone. That is exactly how the istighfar
// screen came to spin for ever, so it is checked here.
//
// Run with: flutter test test/assets_declared_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every asset path the Dart code reads through the bundle.
List<String> _referenced() {
  final paths = <String>[];
  for (final entity in Directory('lib').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final source = entity.readAsStringSync();
    for (final match
        in RegExp(r"loadString\(\s*'([^']+)'").allMatches(source)) {
      paths.add(match.group(1)!);
    }
  }
  return paths;
}

/// The entries under `assets:` in pubspec.yaml, as written.
List<String> _declared() {
  final lines = File('pubspec.yaml').readAsLinesSync();
  final out = <String>[];
  var inside = false;
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed == 'assets:') {
      inside = true;
      continue;
    }
    if (!inside) continue;
    if (!trimmed.startsWith('- ')) {
      if (trimmed.isEmpty || !trimmed.startsWith('-')) break;
    }
    out.add(trimmed.substring(2).trim());
  }
  return out;
}

void main() {
  test('every asset the code loads is declared in pubspec', () {
    final declared = _declared();
    expect(declared, isNotEmpty, reason: 'no assets parsed out of pubspec');
    final missing = <String>[];
    for (final path in _referenced()) {
      final covered = declared.any((entry) =>
          entry.endsWith('/') ? path.startsWith(entry) : path == entry);
      if (!covered) missing.add(path);
    }
    expect(missing, isEmpty,
        reason: 'these are read with rootBundle but never bundled');
  });
}
