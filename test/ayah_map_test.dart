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
    for (final page in [1, 50, 100, 200, 300, 400, 500, 550, 600]) {
      final entry = raw['$page'] as Map;
      final y = (entry['_y'] as List).cast<num>();
      final n = (entry['_n'] as num).toInt();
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
        final cy = (y[0] + (line + 0.5) * (y[1] - y[0]) / n).toDouble();
        final hit = map.hitTest(page, x, cy);
        expect(hit, isNotNull, reason: 'page $page $key has no answer');
        expect(hit!.key, key, reason: 'page $page: tapped $key, got ${hit.key}');
        checked++;
      }
    }
    expect(checked, 18);
  });

  test('an approximate page refuses rather than guesses', () async {
    final map = await AyahMap.load();
    expect(map.hitTest(586, 0.5, 0.5), isNull);
  });
}
