// The printed page answers a tap with the ayah under it. These are the points
// that matter most: the first and the last ayah of a spread of pages.
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/data/ayah_map.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('first and last ayah answer on a spread of pages', () async {
    final map = await AyahMap.load();
    final raw = json.decode(
        await rootBundle.loadString('assets/mushaf/ayah_map.json')) as Map;
    var checked = 0;
    for (final page in List<int>.generate(604, (i) => i + 1)) {
      final entry = raw['$page'] as Map;
      final bands = (entry['_b'] as Map).cast<String, dynamic>();
      final keys = entry.keys.where((k) => !k.startsWith('_')).toList();
      final segs = {for (final k in keys) k: (entry[k] as List).skip(2).toList()};
      final ordered = keys.toList()
        ..sort((a, b) {
          final sa = segs[a]!.first as List;
          final sb = segs[b]!.first as List;
          final c = (sa[0] as num).compareTo(sb[0] as num);
          return c != 0 ? c : (sb[1] as num).compareTo(sa[1] as num);
        });
      for (final key in [ordered.first, ordered.last]) {
        final seg = (segs[key]!.first as List);
        final line = (seg[0] as num).toInt();
        final x0 = (seg[1] as num).toDouble();
        final x1 = (seg[2] as num).toDouble();
        final x = (x0 + x1) / 2;
        final band = (bands['$line'] as List).cast<num>();
        final cy = ((band[0] + band[1]) / 2).toDouble();
        final hit = map.hitTest(page, x, cy);
        expect(hit, isNotNull, reason: 'page $page $key has no answer');
        expect(hit!.key, key, reason: 'page $page: tapped $key, got ${hit.key}');
        checked++;
      }
    }
    expect(checked, 604 * 2);
  });

  test('a page with no data refuses rather than guesses', () async {
    final map = await AyahMap.load();
    // Outside the printed area there is no ayah to answer with.
    expect(map.hitTest(100, 0.5, 0.02), isNull);
  });
}
