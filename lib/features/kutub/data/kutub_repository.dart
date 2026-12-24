import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/arabic_search.dart';

/// The six books, bundled whole.
///
/// Every narration here is the source edition's own text, character for
/// character: no truncation, no diacritic stripping, no re-grading, no chapter
/// headings the app wrote. The search index is derived from that same text at
/// run time and is only ever used for comparing, never for display.
const String kKutubIndexAsset = 'assets/hadith/books/_index.json';
const String kKutubBooksDir = 'assets/hadith/books';

String kutubAssetFor(String id) => '$kKutubBooksDir/$id.json';

/// One collection as the shelf shows it.
class KutubBookInfo {
  const KutubBookInfo({
    required this.id,
    required this.nameAr,
    required this.authorAr,
    required this.count,
    this.asset,
    this.numbering,
    this.note,
  });

  final String id;
  final String nameAr;
  final String authorAr;

  /// Rows in the bundled edition. Split narrations carry their part in the
  /// number itself (402.2), so this is the number of things a reader can open,
  /// not the collection's published hadith count.
  final int count;

  /// The bundled asset, when it does not live under the six books' directory.
  final String? asset;

  /// How this collection numbers itself, when the app has to say so.
  final String? numbering;

  /// What a reader has to know about this collection's place on the shelf.
  final String? note;

  String get assetPath => asset ?? kutubAssetFor(id);
}

class KutubShelf {
  const KutubShelf({
    required this.title,
    required this.source,
    required this.license,
    required this.fetched,
    required this.books,
    this.compilations = const [],
  });

  final String title;
  final String source;
  final String license;
  final String fetched;
  final List<KutubBookInfo> books;

  /// Collections bundled beside the six, with their own numbering. رياض
  /// الصالحين is النووي's compilation, not one of the six, so its 1,896
  /// narrations are counted here and never in [total].
  final List<KutubBookInfo> compilations;

  /// The six books only: 34,532 narrations. Every place that prints this number
  /// means the six.
  int get total => books.fold(0, (sum, book) => sum + book.count);

  int get compilationsTotal =>
      compilations.fold(0, (sum, book) => sum + book.count);

  KutubBookInfo? infoFor(String id) {
    for (final b in [...books, ...compilations]) {
      if (b.id == id) return b;
    }
    return null;
  }
}

/// One narration, as the source prints it.
class KutubNarration {
  const KutubNarration({required this.number, required this.text});

  /// The collection's own number, kept as text because the corpus numbers some
  /// split narrations 402.2 and that part is part of the number.
  final String number;
  final String text;

  /// The end of the narration, for a card in the book's list.
  ///
  /// The matn sits at the end of a narration and the isnad at the start, so a
  /// preview that starts at the beginning shows a chain of names on every card
  /// and tells a reader nothing about which one to open. The tail is the
  /// content, so the tail is what a card carries, cut on a word boundary and
  /// marked with a leading ellipsis. Short narrations are shown whole.
  String get preview {
    const window = 150;
    if (text.length <= window) return text;
    final tail = text.substring(text.length - window);
    final firstSpace = tail.indexOf(' ');
    final cut = firstSpace >= 0 && firstSpace < tail.length - 1
        ? tail.substring(firstSpace + 1)
        : tail;
    return '…$cut';
  }
}

class KutubBook {
  KutubBook({required this.info, required this.narrations});

  final KutubBookInfo info;
  final List<KutubNarration> narrations;

  List<String>? _plain;

  /// The searchable form of every narration in this book, built once.
  List<String> plainTexts() =>
      _plain ??= [for (final n in narrations) plainArabic(n.text)];
}

/// One search result: where it is, which number the collection gives it, and the
/// passage around the match, cut from the source's own words.
class KutubHit {
  const KutubHit({
    required this.book,
    required this.index,
    required this.number,
    required this.snippet,
    required this.matchStart,
    required this.matchEnd,
  });

  final KutubBookInfo book;

  /// The narration's position in its book, which is what السابق and التالي step
  /// through.
  final int index;
  final String number;

  /// Real text, joined from the narration's own words. Never normalised.
  final String snippet;
  final int matchStart;
  final int matchEnd;

  String get before => snippet.substring(0, matchStart);
  String get match => snippet.substring(matchStart, matchEnd);
  String get after => snippet.substring(matchEnd);
}

KutubShelf parseKutubShelf(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  return KutubShelf(
    title: map['title'] as String,
    source: (map['source'] as String?) ?? '',
    license: (map['license'] as String?) ?? '',
    fetched: (map['fetched'] as String?) ?? '',
    books: [
      for (final b in (map['books'] as List<dynamic>))
        KutubBookInfo(
          id: (b as Map<String, dynamic>)['id'] as String,
          nameAr: b['name_ar'] as String,
          authorAr: b['author_ar'] as String,
          count: b['count'] as int,
          asset: b['asset'] as String?,
          numbering: b['numbering'] as String?,
          note: b['note'] as String?,
        ),
    ],
    compilations: [
      for (final b in ((map['compilations'] as List<dynamic>?) ?? const []))
        KutubBookInfo(
          id: (b as Map<String, dynamic>)['id'] as String,
          nameAr: b['name_ar'] as String,
          authorAr: b['author_ar'] as String,
          count: b['count'] as int,
          asset: b['asset'] as String?,
          numbering: b['numbering'] as String?,
          note: b['note'] as String?,
        ),
    ],
  );
}

KutubBook parseKutubBook(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  final meta = map['collection'] as Map<String, dynamic>;
  return KutubBook(
    info: KutubBookInfo(
      id: meta['id'] as String,
      nameAr: meta['name_ar'] as String,
      authorAr: meta['author_ar'] as String,
      count: (meta['count'] as int?) ?? (map['hadiths'] as List<dynamic>).length,
    ),
    narrations: [
      for (final h in (map['hadiths'] as List<dynamic>))
        KutubNarration(
          number: '${(h as Map<String, dynamic>)['n']}',
          text: h['t'] as String,
        ),
    ],
  );
}

/// Builds the result card's passage from the source's own words.
///
/// [at] is the match's offset in the *plain* text and [length] its length there.
/// Word boundaries are the same in both forms, because normalisation removes
/// marks inside words and never touches a space, so counting words in the plain
/// text locates the same words in the real one.
KutubHit snippetHit({
  required KutubBookInfo info,
  required List<KutubNarration> narrations,
  required String plain,
  required int index,
  required int at,
  required int length,
}) {
  final text = narrations[index].text;
  final words = text.split(' ');
  final firstWord = _wordAt(plain, at);
  final lastWord = _wordAt(plain, at + length - 1);
  final from = firstWord - 6 < 0 ? 0 : firstWord - 6;
  final to = lastWord + 14 >= words.length ? words.length - 1 : lastWord + 14;

  final buffer = StringBuffer();
  if (from > 0) buffer.write('…');
  var cursor = buffer.length;
  int? matchStart;
  int? matchEnd;
  for (var i = from; i <= to; i++) {
    if (i > from) {
      buffer.write(' ');
      cursor += 1;
    }
    if (i == firstWord) matchStart = cursor;
    buffer.write(words[i]);
    cursor += words[i].length;
    if (i == lastWord) matchEnd = cursor;
  }
  if (to < words.length - 1) buffer.write('…');

  final snippet = buffer.toString();
  final start = matchStart ?? 0;
  final end = matchEnd ?? start;
  return KutubHit(
    book: info,
    index: index,
    number: narrations[index].number,
    snippet: snippet,
    matchStart: start,
    matchEnd: end < start ? start : end,
  );
}

int _wordAt(String plain, int offset) {
  final limit = offset > plain.length ? plain.length : offset;
  var count = 0;
  for (var i = 0; i < limit; i++) {
    if (plain.codeUnitAt(i) == 0x20) count++;
  }
  return count;
}

/// Holds the parsed books and answers searches over all six.
///
/// Books are parsed on first use and kept, because a search that reloads an
/// 8 MB asset per keystroke is unusable. [clear] drops them when the feature's
/// screen goes away.
class KutubLibrary {
  KutubLibrary({required this.load});

  final Future<String> Function(String assetPath) load;

  KutubShelf? _shelf;
  final Map<String, KutubBook> _books = {};

  Future<KutubShelf> shelf() async =>
      _shelf ??= parseKutubShelf(await load(kKutubIndexAsset));

  Future<KutubBook> book(String id) async {
    final cached = _books[id];
    if (cached != null) return cached;
    final shelf = await this.shelf();
    final info = shelf.infoFor(id);
    return _books[id] = parseKutubBook(
        await load(info?.assetPath ?? kutubAssetFor(id)));
  }

  void clear() => _books.clear();

  /// Searches every bundled book.
  ///
  /// [perBook] keeps one collection from filling the whole list: a reader who
  /// searches a common word gets the same word in all six, which is the point of
  /// having them together.
  Future<List<KutubHit>> search(
    String query, {
    int perBook = 60,
    int cap = 300,
    List<String>? only,
    bool withCompilations = false,
  }) async {
    final q = plainArabic(query.trim());
    if (q.isEmpty) return const [];
    final shelf = await this.shelf();
    final scope = only == null
        ? [...shelf.books, if (withCompilations) ...shelf.compilations]
        : [
            for (final id in only)
              if (shelf.infoFor(id) != null) shelf.infoFor(id)!,
          ];
    final hits = <KutubHit>[];
    for (final info in scope) {
      final parsed = await book(info.id);
      final plains = parsed.plainTexts();
      var found = 0;
      for (var i = 0; i < plains.length; i++) {
        final at = plains[i].indexOf(q);
        if (at < 0) continue;
        hits.add(snippetHit(
          info: info,
          narrations: parsed.narrations,
          plain: plains[i],
          index: i,
          at: at,
          length: q.length,
        ));
        found++;
        if (found >= perBook || hits.length >= cap) break;
      }
      if (hits.length >= cap) break;
    }
    return hits;
  }
}

final kutubLibraryProvider = Provider<KutubLibrary>((ref) {
  final library = KutubLibrary(load: (path) => rootBundle.loadString(path));
  ref.onDispose(library.clear);
  return library;
});

final kutubShelfProvider =
    FutureProvider<KutubShelf>((ref) => ref.watch(kutubLibraryProvider).shelf());

final kutubBookProvider = FutureProvider.family<KutubBook, String>(
    (ref, id) => ref.watch(kutubLibraryProvider).book(id));
