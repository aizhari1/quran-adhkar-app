// A tap on the printed page answers with the ayah on that line, or with the
// short choice of the ayahs that share it. It never answers with the wrong one.
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/data/ayah_map.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Map> rawMap() async =>
      json.decode(await rootBundle.loadString('assets/mushaf/ayah_map.json')) as Map;

  test('every line answers, and never with another ayah', () async {
    final map = await AyahMap.load();
    final raw = await rawMap();
    final all = <String>{};
    final answeredAlone = <String>{};
    var exactTaps = 0;
    var choiceTaps = 0;
    for (final pageKey in raw.keys) {
      final page = int.parse(pageKey as String);
      final entry = raw[pageKey] as Map;
      final bands = (entry['_b'] as Map).cast<String, dynamic>();
      final lines = (entry['_l'] as Map).cast<String, dynamic>();
      for (final lineKey in bands.keys) {
        final b = (bands[lineKey] as List).cast<num>();
        final ayahs = (lines[lineKey] as List)
            .map((e) => (e as List).cast<num>())
            .map((p) => '${p[0].toInt()}:${p[1].toInt()}')
            .toList();
        for (final a in ayahs) {
          all.add(a);
        }
        final ys = <double>[
          ((b[0] + b[1]) / 2).toDouble(),
          (b[0].toDouble() + 0.0008),
          (b[1].toDouble() - 0.0008),
        ];
        for (final y in ys) {
          final hit = map.hitTest(page, 0.5, y);
          expect(hit, isNotNull, reason: 'page $page line $lineKey has no answer');
          if (ayahs.length == 1) {
            expect(hit!.ref, isNotNull,
                reason: 'page $page line $lineKey carries one ayah and must answer with it');
            expect(hit.ref!.key, ayahs.first,
                reason: 'page $page line $lineKey answered ${hit.ref!.key}');
            answeredAlone.add(hit.ref!.key);
            exactTaps++;
          } else {
            expect(hit!.ref, isNull,
                reason: 'page $page line $lineKey carries ${ayahs.length} ayahs and must offer them');
            expect(hit.candidates.map((c) => c.key).toList(), ayahs,
                reason: 'page $page line $lineKey offered the wrong ayahs');
            choiceTaps++;
          }
        }
      }
    }
    // Page 2 carries no map: its text sits in a medallion off the fifteen-line
    // grid and its lines cannot be separated, so a tap there answers nothing
    // rather than a guess. Its five ayahs (2:1-2:5) are the only gap.
    expect(all.length, 6231,
        reason: 'every ayah must be on some line, except page 2\'s five');
    // ignore: avoid_print
    print('ayahs ${all.length} · answered alone from at least one line '
        '${answeredAlone.length} · exact taps $exactTaps · choice taps $choiceTaps');
  });

  test('both sides of every line edge answer their own line', () async {
    final map = await AyahMap.load();
    final raw = await rawMap();
    var edges = 0;
    for (final pageKey in raw.keys) {
      final page = int.parse(pageKey as String);
      final entry = raw[pageKey] as Map;
      final bands = (entry['_b'] as Map).cast<String, dynamic>();
      final lines = (entry['_l'] as Map).cast<String, dynamic>();
      final keys = bands.keys.toList()
        ..sort((a, b) => ((bands[a] as List)[0] as num)
            .compareTo((bands[b] as List)[0] as num));
      String expected(String k) {
        final ayahs = (lines[k] as List).map((e) => '${(e as List)[0]}:${(e as List)[1]}');
        return ayahs.length == 1 ? ayahs.first : 'choice';
      }

      for (var i = 1; i < keys.length; i++) {
        final prev = keys[i - 1];
        final cur = keys[i];
        final prevBottom = ((bands[prev] as List)[1]).toDouble();
        final curTop = ((bands[cur] as List)[0]).toDouble();
        // just inside the line above, and just inside the line below
        final above = map.hitTest(page, 0.5, prevBottom - 0.0006);
        expect(above, isNotNull, reason: 'page $page: nothing just above $cur');
        expect(above!.ref?.key ?? 'choice', expected(prev),
            reason: 'page $page: above $cur answered ${above.ref?.key}');
        final below = map.hitTest(page, 0.5, curTop + 0.0006);
        expect(below, isNotNull, reason: 'page $page: nothing just below $cur');
        expect(below!.ref?.key ?? 'choice', expected(cur),
            reason: 'page $page: below $cur answered ${below.ref?.key}');
        edges += 2;
      }
    }
    expect(edges, greaterThan(8000));
    // ignore: avoid_print
    print('line edges checked $edges');
  });

  test('a tap outside the printed text answers nothing', () async {
    final map = await AyahMap.load();
    expect(map.hitTest(100, 0.5, 0.01), isNull);
    expect(map.hitTest(604, 0.5, 0.99), isNull);
  });
}
