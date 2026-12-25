import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quran/data/surah_metadata.dart';

/// The children's corner.
///
/// Every line here is a slice of a narration that already ships in the app, cut
/// from the vocalised text by `tool/build_kids.py` and asserted to be present in
/// that narration. The app adds no sentence about the religion: it orders the
/// Prophet's own words and, on the card, opens the narration whole.
const String kKidsAsset = 'assets/kids/kids.json';

class KidsStep {
  const KidsStep({required this.label, required this.text, this.image});

  /// The position's name, taken from the narration's own word for it.
  final String label;

  /// The narration's words for this step, verbatim.
  final String text;

  /// The step's own illustration, when the set the user sent covers this step.
  /// Steps the set does not cover carry none rather than borrowing a picture
  /// of the step beside them.
  final String? image;
}

class KidsEntry {
  const KidsEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.book,
    required this.number,
    required this.steps,
    required this.quote,
    this.image,
  });

  final String id;
  final String title;
  final String subtitle;

  /// The collection the words come from, and the number it gives them.
  final String book;
  final String number;

  final List<KidsStep> steps;

  /// A single passage, when the entry is one sentence rather than a sequence.
  final String quote;

  /// The entry's own illustration, for a single passage that has one.
  final String? image;

  bool get isSequence => steps.isNotEmpty;
}

class KidsSection {
  const KidsSection({
    required this.title,
    required this.note,
    required this.entries,
  });

  final String title;
  final String note;
  final List<KidsEntry> entries;
}

KidsSection parseKidsSection(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  return KidsSection(
    title: map['title'] as String,
    note: (map['note'] as String?) ?? '',
    entries: [
      for (final e in (map['entries'] as List<dynamic>))
        KidsEntry(
          id: (e as Map<String, dynamic>)['id'] as String,
          title: e['title'] as String,
          subtitle: (e['subtitle'] as String?) ?? '',
          book: e['book'] as String,
          number: '${e['number']}',
          quote: (e['quote'] as String?) ?? '',
          image: e['image'] as String?,
          steps: [
            for (final s in ((e['steps'] as List<dynamic>?) ?? const []))
              KidsStep(
                label: (s as Map<String, dynamic>)['label'] as String,
                text: s['text'] as String,
                image: s['image'] as String?,
              ),
          ],
        ),
    ],
  );
}

/// One short surah, read from the app's own mushaf with its الميسر tafsir.
class KidsSurah {
  const KidsSurah({required this.number, required this.name, required this.verses});

  final int number;
  final String name;
  final List<KidsVerse> verses;
}

class KidsVerse {
  const KidsVerse({required this.ayah, required this.text, required this.tafsir});

  final int ayah;
  final String text;
  final String tafsir;
}

/// The surahs a child learns first, in mushaf order.
const List<int> kKidsSurahs = [1, 103, 108, 110, 112, 113, 114];

const Map<int, String> _surahNames = {
  1: 'الفاتحة',
  103: 'العصر',
  108: 'الكوثر',
  110: 'النصر',
  112: 'الإخلاص',
  113: 'الفلق',
  114: 'الناس',
};

List<KidsSurah> parseKidsSurahs(String quranRaw, String tafsirRaw) {
  final pages = jsonDecode(quranRaw) as List<dynamic>;
  final tafsir = jsonDecode(tafsirRaw) as Map<String, dynamic>;
  final bySurah = <int, List<KidsVerse>>{};
  for (final page in pages) {
    for (final row in page as List<dynamic>) {
      final surah = (row as List<dynamic>)[0] as int;
      if (!kKidsSurahs.contains(surah)) continue;
      final ayah = row[1] as int;
      bySurah.putIfAbsent(surah, () => []).add(KidsVerse(
            ayah: ayah,
            text: row[2] as String,
            tafsir: (tafsir['$surah:$ayah'] as String?) ?? '',
          ));
    }
  }
  return [
    for (final n in kKidsSurahs)
      KidsSurah(
        number: n,
        name: _surahNames[n]!,
        verses: bySurah[n] ?? const [],
      ),
  ];
}

final kidsSectionProvider = FutureProvider<KidsSection>((ref) async =>
    parseKidsSection(await rootBundle.loadString(kKidsAsset)));

final kidsSurahsProvider = FutureProvider<List<KidsSurah>>((ref) async {
  final quran = await rootBundle.loadString('assets/quran/quran.json');
  final tafsir = await rootBundle.loadString('assets/tafsir/muyassar.json');
  return parseKidsSurahs(quran, tafsir);
});

/// A prophet's story, as the Quran tells it: scenes of verses in order, with no
/// sentence written by the app between them.
const String kKidsStoriesAsset = 'assets/kids/stories.json';

class KidsStory {
  const KidsStory({
    required this.id,
    required this.title,
    required this.scenes,
    this.range = '',
    this.ranges = const [],
    this.lines = const [],
  });

  final String id;
  final String title;

  /// Each scene is one page: the verses it names, in mushaf order.
  final List<List<String>> scenes;

  /// The verses the story claims to tell, start to end. The scenes must cover
  /// it with no gaps, or the page counter would lie. A story that the Quran
  /// tells in more than one place lists a passage per place, in the order the
  /// story is told here.
  final String range;
  final List<String> ranges;

  /// One line before each scene, stating what that scene's verses state.
  final List<String> lines;
}

class KidsScene {
  const KidsScene({
    required this.verses,
    required this.surahName,
    this.line = '',
  });

  final List<KidsVerse> verses;
  final String surahName;

  /// What this scene's verses say, and nothing more.
  final String line;
}

List<KidsStory> parseKidsStories(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  return [
    for (final s in (map['stories'] as List<dynamic>))
      KidsStory(
        id: (s as Map<String, dynamic>)['id'] as String,
        title: s['title'] as String,
        range: (s['range'] as String?) ?? '',
        ranges: [
          for (final r in ((s['ranges'] as List<dynamic>?) ??
              [if (((s['range'] as String?) ?? '') != '') s['range'] as String]))
            r as String,
        ],
        scenes: [
          for (final scene in (s['scenes'] as List<dynamic>))
            [
              for (final ref in ((scene as Map<String, dynamic>)['ayahs'] as List<dynamic>))
                ref as String,
            ],
        ],
        lines: [
          for (final scene in (s['scenes'] as List<dynamic>))
            ((scene as Map<String, dynamic>)['line'] as String?) ?? '',
        ],
      ),
  ];
}

/// Resolves a story's references against the app's own mushaf and tafsir.
List<KidsScene> buildKidsScenes(
    KidsStory story, String quranRaw, String tafsirRaw) {
  final pages = jsonDecode(quranRaw) as List<dynamic>;
  final tafsir = jsonDecode(tafsirRaw) as Map<String, dynamic>;
  final byRef = <String, KidsVerse>{};
  final names = <int, String>{};
  for (final page in pages) {
    for (final row in page as List<dynamic>) {
      final r = row as List<dynamic>;
      final surah = r[0] as int;
      final ayah = r[1] as int;
      byRef['$surah:$ayah'] = KidsVerse(
        ayah: ayah,
        text: r[2] as String,
        tafsir: (tafsir['$surah:$ayah'] as String?) ?? '',
      );
      names[surah] ??= surahByNumber(surah).nameArabic;
    }
  }
  return [
    for (var i = 0; i < story.scenes.length; i++)
      KidsScene(
        verses: [
          for (final ref in story.scenes[i])
            if (byRef.containsKey(ref)) byRef[ref]!,
        ],
        surahName:
            names[int.parse(story.scenes[i].first.split(':').first)] ?? '',
        line: i < story.lines.length ? story.lines[i] : '',
      ),
  ];
}

final kidsStoriesProvider = FutureProvider<List<KidsStory>>((ref) async =>
    parseKidsStories(await rootBundle.loadString(kKidsStoriesAsset)));

/// One story's scenes, resolved against the bundled mushaf and tafsir.
final kidsScenesProvider =
    FutureProvider.family<List<KidsScene>, String>((ref, id) async {
  final stories = await ref.watch(kidsStoriesProvider.future);
  final found = stories.where((s) => s.id == id).toList();
  if (found.isEmpty) return const [];
  final quran = await rootBundle.loadString('assets/quran/quran.json');
  final tafsir = await rootBundle.loadString('assets/tafsir/muyassar.json');
  return buildKidsScenes(found.single, quran, tafsir);
});
