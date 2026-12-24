// The three facts a narration's own text can give, on the real bundled books:
// the narrator the isnad names, the grade the book itself states, and the words
// to hand الدرر السنية. Nothing here may invent a grade.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/features/kutub/data/hadith_fields.dart';

Future<List<Map<String, dynamic>>> _book(String name) async {
  final raw = await rootBundle.loadString('assets/hadith/books/$name.json');
  return [
    for (final h in (json.decode(raw) as Map<String, dynamic>)['hadiths'] as List)
      (h as Map).cast<String, dynamic>(),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the narrator is the last name the isnad puts before the Prophet',
      () async {
    final bukhari = await _book('bukhari');
    expect(narratorOf(bukhari[0]['t'] as String), 'عمر بن الخطاب');
    expect(narratorOf(bukhari[2]['t'] as String), 'عائشة أم المؤمنين');
    final muslim = await _book('muslim');
    final fourth = muslim.firstWhere((h) => h['n'] == 4);
    expect(narratorOf(fourth['t'] as String), 'أبي هريرة');
  });

  test('a narrator is a name, never a piece of the chain', () async {
    for (final book in ['bukhari', 'tirmidhi', 'nasai']) {
      for (final h in (await _book(book)).take(120)) {
        final narrator = narratorOf(h['t'] as String);
        if (narrator == null) continue;
        expect(narrator, isNot(contains('حدثنا')));
        expect(narrator, isNot(contains('عن ')));
        expect(narrator.split(' ').length, lessThanOrEqualTo(6));
      }
    }
  });

  test('the grade is the book\'s own sentence, and only where it says one',
      () async {
    final tirmidhi = await _book('tirmidhi');
    final sixth = tirmidhi.firstWhere((h) => h['n'] == 6);
    expect(gradeOf(sixth['t'] as String), 'هذا حديث حسن صحيح');
    // صحيح البخاري states no per-hadith grade, and the app must not make one up.
    final bukhari = await _book('bukhari');
    for (final h in bukhari.take(200)) {
      expect(gradeOf(h['t'] as String), isNull);
    }
  });

  test('the Dorar query is the matn, not the chain', () async {
    final bukhari = await _book('bukhari');
    final query = dorarQueryOf(bukhari[0]['t'] as String);
    expect(query, startsWith('إنما الأعمال بالنيات'));
    expect(query, isNot(contains('حدثنا')));
    final uri = dorarSearchUri(query);
    expect(uri.host, 'dorar.net');
    expect(uri.path, '/hadith/search');
    expect(uri.queryParameters['q'], query);
  });
}
