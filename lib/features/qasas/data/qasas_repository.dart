import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One verse and the al-Muyassar tafsir that sits beside it.
class QasasVerse {
  const QasasVerse({
    required this.ayah,
    required this.text,
    required this.tafsir,
  });

  final int ayah;
  final String text;
  final String tafsir;
}

/// A surah God named after one of The user's prophets, whole and in order.
class QasasSurah {
  const QasasSurah({
    required this.number,
    required this.name,
    required this.verses,
  });

  final int number;
  final String name;
  final List<QasasVerse> verses;
}

/// One narration of Bukhari's كتاب أحاديث الأنبياء, the third layer.
class QasasNarration {
  const QasasNarration({required this.number, required this.text});

  final int number;
  final String text;

  /// The matn sits at the end of a narration, so a card carries the tail.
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

class QasasCollection {
  const QasasCollection({
    required this.title,
    required this.source,
    required this.note,
    required this.surahs,
    required this.hadithBookName,
    required this.narrations,
  });

  final String title;
  final String source;
  final String note;
  final List<QasasSurah> surahs;

  /// Bukhari's كتاب أحاديث الأنبياء, read the way السيرة reads because it is
  /// the same book.
  final String hadithBookName;
  final List<QasasNarration> narrations;

  int get verseCount =>
      surahs.fold(0, (sum, surah) => sum + surah.verses.length);
}

QasasCollection parseQasasCollection(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  return QasasCollection(
    title: map['title'] as String,
    source: map['source'] as String,
    note: (map['note'] as String?) ?? '',
    surahs: [
      for (final s in (map['surahs'] as List<dynamic>))
        QasasSurah(
          number: ((s as Map<String, dynamic>)['n'] as num).toInt(),
          name: s['name'] as String,
          verses: [
            for (final v in (s['verses'] as List<dynamic>))
              QasasVerse(
                ayah: ((v as Map<String, dynamic>)['a'] as num).toInt(),
                text: v['text'] as String,
                tafsir: (v['tafsir'] as String?) ?? '',
              ),
          ],
        ),
    ],
    hadithBookName:
        ((map['hadiths'] as Map<String, dynamic>)['name'] as String?) ??
            'أحاديث الأنبياء',
    narrations: [
      for (final h
          in ((map['hadiths'] as Map<String, dynamic>)['narrations']
              as List<dynamic>))
        QasasNarration(
          number: ((h as Map<String, dynamic>)['n'] as num).toInt(),
          text: h['text'] as String,
        ),
    ],
  );
}

final qasasProvider = FutureProvider<QasasCollection>((ref) async =>
    parseQasasCollection(await rootBundle.loadString('assets/qasas/qasas.json')));
