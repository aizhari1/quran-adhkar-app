import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One hadith, exactly as the source edition carries it: the number the
/// collection gives it, and the text with its takhrij (who narrated it) inside
/// the text, where the source puts it.
///
/// Nothing here is rewritten, shortened, graded or paraphrased by the app. The
/// grading a reader sees is whatever the source states in the text itself, which
/// is the only form of it this app is entitled to show.
class HadithEntry {
  const HadithEntry({required this.number, required this.text});

  final int number;
  final String text;

  /// The opening of the text for the list card. Cut on a word boundary so a
  /// card never ends mid-word.
  String get opening {
    const max = 150;
    if (text.length <= max) return text;
    final cut = text.substring(0, max);
    final space = cut.lastIndexOf(' ');
    return '${space > 60 ? cut.substring(0, space) : cut}…';
  }

  /// The takhrij as the source states it: the tail of the text from the point
  /// where the source names who narrated the hadith. It is the source's own
  /// sentence, not a label the app invented.
  String? get takhrij {
    for (final marker in const ['رَوَاهُ', 'رَوَاه', 'رواه']) {
      final at = text.lastIndexOf(marker);
      if (at > text.length ~/ 3) return text.substring(at).trim();
    }
    return null;
  }
}

class HadithCollection {
  const HadithCollection({
    required this.name,
    required this.nameEnglish,
    required this.edition,
    required this.sourceUrl,
    required this.license,
    required this.fetched,
    required this.hadiths,
  });

  final String name;
  final String nameEnglish;
  final String edition;
  final String sourceUrl;
  final String license;
  final String fetched;
  final List<HadithEntry> hadiths;

  HadithEntry? byNumber(int number) {
    for (final h in hadiths) {
      if (h.number == number) return h;
    }
    return null;
  }
}

/// Parses the bundled collection. Kept separate from the provider so a test can
/// build the same object from the same file without an asset bundle.
HadithCollection parseHadithCollection(String raw) {
  final json = jsonDecode(raw) as Map<String, dynamic>;
  final meta = json['collection'] as Map<String, dynamic>;
  final list = json['hadiths'] as List<dynamic>;
  return HadithCollection(
    name: meta['name_ar'] as String,
    nameEnglish: meta['name_en'] as String,
    edition: meta['edition'] as String,
    sourceUrl: meta['source_url'] as String,
    license: meta['license'] as String,
    fetched: meta['fetched'] as String,
    hadiths: [
      for (final item in list)
        HadithEntry(
          number: (item as Map<String, dynamic>)['n'] as int,
          text: item['text'] as String,
        ),
    ],
  );
}

final hadithCollectionProvider = FutureProvider<HadithCollection>((ref) async {
  final raw = await rootBundle.loadString('assets/hadith/nawawi40.json');
  return parseHadithCollection(raw);
});
