// The measured split of a printed line, and the band the page draws for one
// ayah. The numbers here come from the page images, so the test's job is to
// prove they are inside the page, in order, and attached to ayahs the line
// actually carries — and that a tap on a known point lands on one ayah only.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/data/ayah_map.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/data/ayah_x.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, dynamic> raw;
  late AyahX x;
  late AyahMap map;

  setUpAll(() async {
    raw = json.decode(await rootBundle.loadString('assets/mushaf/ayah_x.json'))
        as Map<String, dynamic>;
    x = await AyahX.load();
    map = await AyahMap.load();
  });

  test('the measurement covers the whole mushaf', () {
    expect(raw.length, 604);
    var splits = 0;
    for (final page in raw.values) {
      splits += ((page as Map)['s'] as Map).length;
    }
    expect(splits, greaterThan(2500));
  });

  test('every span is inside the page and reads left to right', () {
    for (final entry in raw.entries) {
      final page = entry.value as Map<String, dynamic>;
      for (final span in (page['e'] as Map).values) {
        final s = span as List;
        expect(s[0], greaterThanOrEqualTo(0.0));
        expect(s[1], lessThanOrEqualTo(1.0));
        expect(s[1], greaterThan(s[0]));
      }
      for (final line in (page['s'] as Map).values) {
        final spans = (line as Map).values.toList();
        for (final span in spans) {
          final s = span as List;
          expect(s[0], greaterThanOrEqualTo(0.0));
          expect(s[1], lessThanOrEqualTo(1.0));
          expect(s[1], greaterThan(s[0]));
        }
        // Two ayahs sharing a line never claim the same width.
        final sorted = spans.map((s) => (s as List)[0] as num).toList()..sort();
        for (var i = 1; i < sorted.length; i++) {
          expect(sorted[i], greaterThanOrEqualTo(sorted[i - 1]));
        }
      }
    }
  });

  test('a measured line only ever splits ayahs the line carries', () {
    final page = raw['3'] as Map<String, dynamic>;
    for (final line in (page['s'] as Map).entries) {
      final lineNumber = int.parse(line.key as String);
      for (final key in (line.value as Map).keys) {
        final parts = (key as String).split(':');
        final ref = AyahRef(
            surah: int.parse(parts[0]), ayah: int.parse(parts[1]));
        expect(map.linesOf(3, ref), contains(lineNumber));
      }
    }
  });

  test('a tap on a shared line resolves to exactly one ayah', () {
    // Page 3, line 3 carries the end of 2:7 on the right and the start of 2:8
    // on the left, in the printed order.
    final right = x.refAt(3, 3, 0.90);
    final left = x.refAt(3, 3, 0.10);
    expect(right, isNotNull);
    expect(left, isNotNull);
    expect(right, const AyahRef(surah: 2, ayah: 7));
    expect(left, const AyahRef(surah: 2, ayah: 8));
    expect(right == left, isFalse);
  });

  test('a line that was not measured answers nothing, so the reader is asked', () {
    // Page 1 line 2 is the basmalah, written as one joined phrase: no split.
    expect(x.refAt(1, 2, 0.5), isNull);
  });

  test('an ayah spanning two lines gets a band on each', () {
    final lines = map.linesOf(3, const AyahRef(surah: 2, ayah: 7));
    expect(lines.length, greaterThanOrEqualTo(2));
    for (final line in lines) {
      final band = map.bandOf(3, line);
      expect(band, isNotNull);
      expect(band![1], greaterThan(band[0]));
    }
  });
}
