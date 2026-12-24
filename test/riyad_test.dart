// رياض الصالحين as its own collection: 1,896 narrations in النووي's own order,
// numbered 1–1896, sitting beside the six and never inside their 34,532.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/features/kutub/data/kutub_repository.dart';

Future<String> _load(String path) async => File(path).readAsStringSync();

void main() {
  final library = KutubLibrary(load: _load);

  test('the six keep 34,532 and رياض الصالحين is counted apart', () async {
    final shelf = await library.shelf();
    expect(shelf.books.length, 6);
    expect(shelf.total, 34532);
    expect(shelf.compilations.length, 1);

    final riyad = shelf.compilations.single;
    expect(riyad.id, 'riyad');
    expect(riyad.nameAr, 'رياض الصالحين');
    expect(riyad.count, 1896);
    expect(riyad.numbering, '١–١٨٩٦');
    expect(riyad.note, isNotNull);
    expect(shelf.compilationsTotal, 1896);
    // The total that the shelf header and the search label print is the six.
    expect(shelf.total + shelf.compilationsTotal, 36428);
  });

  test('every narration is present, numbered 1–1896 in order', () async {
    final book = await library.book('riyad');
    expect(book.narrations.length, 1896);
    expect(book.narrations.first.number, '1');
    expect(book.narrations.last.number, '1896');
    for (var i = 0; i < 1896; i++) {
      expect(book.narrations[i].number, '${i + 1}');
    }
    expect(book.narrations.first.text, contains('الحياء'));
    // Verbatim from the source, including the source's own takhrij.
    expect(book.narrations.first.text, contains('متفق عليه'));
    // A matn long enough to be the whole narration, not a truncation.
    final longest = book.narrations
        .map((n) => n.text.length)
        .reduce((a, b) => a > b ? a : b);
    expect(longest, greaterThan(1000));
  });

  test('the twenty كتب are the source\'s own headings', () async {
    final raw = jsonDecode(await _load('assets/hadith/other/riyad.json'))
        as Map<String, dynamic>;
    final chapters = raw['chapters'] as List<dynamic>;
    expect(chapters.length, 20);
    final titles = [
      for (final c in chapters) (c as Map<String, dynamic>)['title'] as String
    ];
    expect(titles.first, contains('المقدمات'));
    expect(titles.any((t) => t.contains('الأدب')), isTrue);
    // No باب headings: the data does not carry them, so none are invented.
    expect(raw['collection']['source_note'], contains('لم تُخترع'));
  });

  test('a search across the six never reaches into رياض الصالحين', () async {
    final six = await library.search('الحياء', perBook: 5, cap: 40);
    expect(six, isNotEmpty);
    expect(six.where((h) => h.book.id == 'riyad'), isEmpty);

    final withRiyad =
        await library.search('الحياء', perBook: 5, cap: 40, withCompilations: true);
    expect(withRiyad.where((h) => h.book.id == 'riyad'), isNotEmpty);
  });

  test('a search inside رياض الصالحين alone answers from its own text',
      () async {
    final hits = await library.search('الحياء من الإيمان', only: ['riyad']);
    expect(hits, isNotEmpty);
    expect(hits.every((h) => h.book.id == 'riyad'), isTrue);
    expect(hits.first.book.nameAr, 'رياض الصالحين');
    // The snippet is cut from the source's own words, not rewritten.
    expect(hits.first.snippet, contains('الحياء'));
  });
}
