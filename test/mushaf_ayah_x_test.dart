// The horizontal split between ayahs sharing a printed line. It was measured
// on the plain plates, and the plates are now the Complex's ornamented ones, so
// the table is deliberately empty: a shared line asks the reader instead of
// opening a guessed ayah. This test holds that state until the split is
// measured again on the new plates.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/data/ayah_map.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/data/ayah_x.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the split table is empty, so every shared line asks', () async {
    final raw = json.decode(await rootBundle.loadString('assets/mushaf/ayah_x.json'))
        as Map<String, dynamic>;
    expect(raw, isEmpty);
    final x = await AyahX.load();
    expect(x.refAt(3, 3, 0.9), isNull);
    expect(x.extentOf(3, 3), isNull);
  });

  test('the line bands themselves still answer, page 3', () async {
    final map = await AyahMap.load();
    final lines = map.linesOf(3, const AyahRef(surah: 2, ayah: 7));
    expect(lines.length, greaterThanOrEqualTo(2));
    for (final line in lines) {
      final band = map.bandOf(3, line);
      expect(band, isNotNull);
      expect(band![1], greaterThan(band[0]));
    }
  });
}
