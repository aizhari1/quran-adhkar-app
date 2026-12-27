import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// تراجم الرواة: تقريب التهذيب لابن حجر, the whole book, bundled once.
///
/// The book describes each narrator in one sentence: his name and lineage, the
/// rank he reached in ابن حجر's own words, the generation he belongs to, and
/// when he died. The app quotes that sentence and adds no judgement of its own
/// — the verdict shown to a reader is always the book's wording, never a label
/// this app produced.
///
/// See `assets/narrators/README.md` for the edition, the licence (CC BY-NC-SA
/// 4.0, non-commercial) and exactly which fields are the book's and which are
/// mechanical readings of it.
const String kTaqribAsset = 'assets/narrators/taqrib.json.gz';

/// The letters only, so a chain's spelling finds the book's spelling: no
/// harakat, no hamza seats, no ta marbuta, no alif maqsura.
String taqribFold(String text) {
  final out = StringBuffer();
  for (final c in text.runes) {
    if ((c >= 0x0610 && c <= 0x061A) ||
        (c >= 0x064B && c <= 0x065F) ||
        c == 0x0670 ||
        c == 0x0640 ||
        (c >= 0x06D6 && c <= 0x06ED)) {
      continue;
    }
    var ch = c;
    if (ch == 0x0623 || ch == 0x0625 || ch == 0x0622) ch = 0x0627;
    if (ch == 0x0649) ch = 0x064A;
    if (ch == 0x0629) ch = 0x0647;
    if (ch != 0x20 && (ch < 0x0621 || ch > 0x064A)) {
      out.write(' ');
      continue;
    }
    out.writeCharCode(ch);
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// One narrator as تقريب التهذيب describes him.
class TaqribEntry {
  const TaqribEntry({
    required this.number,
    required this.name,
    required this.rank,
    required this.tabaqa,
    required this.death,
    required this.text,
    required this.fold,
  });

  /// The book's own entry number.
  final int number;

  /// The sentence up to its first rank word or generation phrase.
  final String name;

  /// The rank phrase the sentence contains, in the book's words. Null when the
  /// sentence uses none of the twelve.
  final String? rank;

  /// 1..12, from «من العاشرة» and its like. Null when the sentence gives none.
  final int? tabaqa;

  /// The words after «مات سنة». Null when the sentence gives none.
  final String? death;

  /// The book's sentence, whole.
  final String text;

  /// [name] folded for comparison.
  final String fold;

  /// The words that identify the man, without his whole lineage.
  String get shortName {
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.length <= 6) return name;
    return '${words.take(6).join(' ')}…';
  }
}

const List<String> kTabaqaWords = [
  '',
  'الأولى',
  'الثانية',
  'الثالثة',
  'الرابعة',
  'الخامسة',
  'السادسة',
  'السابعة',
  'الثامنة',
  'التاسعة',
  'العاشرة',
  'الحادية عشرة',
  'الثانية عشرة',
];

final RegExp _generationInText = RegExp(
    r'الطبقة (الأولى|الثانية|الثالثة|الرابعة|الخامسة|السادسة|السابعة|الثامنة|التاسعة|العاشرة|الحادية عشرة|الثانية عشرة)');

/// The generation the sentence names, when it is phrased «رأس الطبقة الرابعة»
/// rather than «من الرابعة».
int? _tabaqaOf(String text) {
  final match = _generationInText.firstMatch(text);
  if (match == null) return null;
  final index = kTabaqaWords.indexOf(match.group(1)!);
  return index > 0 ? index : null;
}

class TaqribBook {
  TaqribBook._(this.entries, this.work, this.author, this.edition, this.license);

  final List<TaqribEntry> entries;
  final String work;
  final String author;
  final String edition;
  final String license;

  static TaqribBook parse(String json) {
    final map = jsonDecode(json) as Map<String, dynamic>;
    final rows = (map['entries'] as List).cast<Map<String, dynamic>>();
    final entries = <TaqribEntry>[
      for (final row in rows)
        TaqribEntry(
          number: (row['n'] as num).toInt(),
          name: (row['name'] as String?) ?? '',
          rank: row['rank'] as String?,
          tabaqa: (row['tabaqa'] as num?)?.toInt() ??
              _tabaqaOf((row['text'] as String?) ?? ''),
          death: row['death'] as String?,
          text: (row['text'] as String?) ?? '',
          fold: (row['norm'] as String?) ?? taqribFold((row['name'] as String?) ?? ''),
        ),
    ];
    return TaqribBook._(
      entries,
      (map['work'] as String?) ?? 'تقريب التهذيب',
      (map['author'] as String?) ?? 'ابن حجر العسقلاني',
      (map['edition'] as String?) ?? '',
      (map['license'] as String?) ?? '',
    );
  }

  /// The entries a chain's short name can mean.
  ///
  /// An exact name wins outright. Otherwise the book's entries that open with
  /// the name come first, then the ones that name him in passing, and the
  /// reader is handed all of them to choose from rather than one picked here.
  List<TaqribEntry> lookup(String chainName, {int limit = 8}) {
    final q = taqribFold(chainName);
    if (q.isEmpty) return const [];
    final exact = <TaqribEntry>[];
    final opens = <TaqribEntry>[];
    final inside = <TaqribEntry>[];
    for (final entry in entries) {
      if (entry.fold == q) {
        exact.add(entry);
      } else if (entry.fold.startsWith('$q ')) {
        if (opens.length < limit) opens.add(entry);
      } else if (entry.fold.contains(' $q ')) {
        if (inside.length < limit) inside.add(entry);
      }
    }
    final all = [...exact, ...opens, ...inside];
    return all.length > limit ? all.sublist(0, limit) : all;
  }
}

final taqribBookProvider = FutureProvider<TaqribBook>((ref) async {
  final data = await rootBundle.load(kTaqribAsset);
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  return TaqribBook.parse(utf8.decode(gzip.decode(bytes)));
});
