import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One narration, exactly as the source prints it.
class SeerahNarration {
  const SeerahNarration({required this.number, required this.text});

  final int number;
  final String text;

  /// The end of the narration, for a list card.
  ///
  /// The matn sits at the end of a narration and the isnad at the start, so a
  /// preview that starts at the beginning shows a reader nothing but a chain of
  /// names. The tail is the content, so the tail is what a card carries, with a
  /// leading ellipsis to say it is the end of something longer. Short texts are
  /// shown whole.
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

/// One of Bukhari's books, in its own order and with its own numbering.
class SeerahBook {
  const SeerahBook({
    required this.book,
    required this.name,
    required this.narrations,
  });

  final int book;
  final String name;
  final List<SeerahNarration> narrations;
}

class SeerahCollection {
  const SeerahCollection({
    required this.title,
    required this.source,
    required this.licenseNote,
    required this.books,
  });

  final String title;
  final String source;
  final String licenseNote;
  final List<SeerahBook> books;

  int get total =>
      books.fold(0, (sum, book) => sum + book.narrations.length);
}

SeerahCollection parseSeerahCollection(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  return SeerahCollection(
    title: map['title'] as String,
    source: map['source'] as String,
    licenseNote: (map['licenseNote'] as String?) ?? '',
    books: [
      for (final b in (map['books'] as List<dynamic>))
        SeerahBook(
          book: ((b as Map<String, dynamic>)['book'] as num).toInt(),
          name: b['name'] as String,
          narrations: [
            for (final h in (b['hadiths'] as List<dynamic>))
              SeerahNarration(
                number: ((h as Map<String, dynamic>)['n'] as num).toInt(),
                text: h['text'] as String,
              ),
          ],
        ),
    ],
  );
}

final seerahProvider = FutureProvider<SeerahCollection>((ref) async =>
    parseSeerahCollection(
        await rootBundle.loadString('assets/seerah/seerah.json')));
