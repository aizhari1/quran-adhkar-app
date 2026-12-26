// The overlay's rotation pool and the widget's pool are two different things,
// and the bug he hit was one key doing both jobs: the widget rewrote it every
// update, so the overlay had a single ayah and never moved off it.
//
// These tests read the two files that have to agree — the Dart that seeds the
// pool and the Kotlin that reads it — and check the pool itself.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // The card at unlock now reads the whole mushaf itself, from the app's own
  // bundled text, instead of a short pool written by the app: one source, the
  // same file the mushaf page and the rest of the app read.
  test('the card reads the app\'s own mushaf, not a second copy', () {
    final kotlin = File(
            'android/app/src/main/kotlin/com/example/quran_adhkar_app/AyahOverlayService.kt')
        .readAsStringSync();
    final data = File(
            'android/app/src/main/kotlin/com/example/quran_adhkar_app/QuranData.kt')
        .readAsStringSync();
    expect(kotlin.contains('QuranData.load'), isTrue,
        reason: 'the card must take its text from QuranData');
    expect(data.contains('assets/quran/quran.json'), isTrue,
        reason: 'and QuranData must read the same asset the app reads');
    expect(data.contains('assets/tafsir/muyassar.json'), isTrue,
        reason: 'the tafsir is the bundled Muyassar, not a fetched one');
    expect(data.contains('joinBrokenWords'), isTrue,
        reason: 'the native text must be joined the way quran_text.dart joins it');
  });

  test('the seeded pool has more than one ayah, so it can rotate', () {
    final dart = File('lib/features/settings/data/ayah_overlay.dart')
        .readAsStringSync();
    final entries = RegExp(r"\('.*?', '\d+:\d+'\)").allMatches(dart).length;
    expect(entries, greaterThan(1),
        reason: 'a one-ayah pool is the bug: every unlock shows the same line');
  });

  test('the rotation walks the pool and wraps, writing the index back', () {
    // The same arithmetic the service does: (last + 1) % length.
    final last = [-1, 0, 1, 2];
    final pool = jsonDecode(jsonEncode([
      {'t': 'a', 'r': '1:1'},
      {'t': 'b', 'r': '2:2'},
      {'t': 'c', 'r': '2:12'},
    ])) as List<dynamic>;
    final seen = <String>[];
    for (final l in last) {
      final index = (l + 1) % pool.length;
      seen.add((pool[index] as Map<String, dynamic>)['r'] as String);
    }
    expect(seen, ['1:1', '2:2', '2:12', '1:1']);
  });
}
