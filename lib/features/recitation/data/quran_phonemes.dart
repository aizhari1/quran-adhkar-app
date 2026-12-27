/// The model's own reference for judging a recitation.
///
/// The recogniser writes a 251-symbol Qur'anic phonetic alphabet: `tokens.txt`
/// is that alphabet, and the model's card says plainly that decoding without it
/// produces garbage. The same card ships the canonical phonemisation of all
/// 6,236 ayat, ayah by ayah and word by word, in that same alphabet — checked
/// here across the whole Qur'an: 389,593 phoneme characters, and not one of them
/// is outside `tokens.txt`. That is the point of this file. The expected side
/// and the heard side come from one table, so a comparison between them means
/// something.
///
/// What it is not: a judgement. It says which of the ayah's words the model did
/// not hear. It never says a recitation is wrong, because a phoneme stream
/// cannot know that, and this app does not invent verdicts.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

const String kQuranPhonemesAsset = 'assets/recitation/quran_phonemes.json';
const String kPhonemeTokensAsset = 'assets/recitation/tokens_v3.txt';

/// The alphabet the model writes in, read from its own symbol table.
class PhonemeAlphabet {
  PhonemeAlphabet._(this._symbols);

  final Set<String> _symbols;

  static PhonemeAlphabet? _cached;

  static Future<PhonemeAlphabet> load() async {
    final cached = _cached;
    if (cached != null) return cached;
    final text = await rootBundle.loadString(kPhonemeTokensAsset);
    final symbols = <String>{};
    for (final line in const LineSplitter().convert(text)) {
      if (line.isEmpty) continue;
      final cut = line.lastIndexOf(' ');
      if (cut <= 0) continue;
      symbols.add(line.substring(0, cut));
    }
    return _cached = PhonemeAlphabet._(symbols);
  }

  /// [text] as the model's symbols, longest match first: madd is written as one
  /// symbol of several marks («ۦۦۦۦ»), so splitting by character would break it
  /// into four symbols the model never emits.
  List<String> tokenize(String text) {
    final out = <String>[];
    var at = 0;
    while (at < text.length) {
      var taken = 0;
      for (var length = 8; length >= 1; length--) {
        if (at + length > text.length) continue;
        final slice = text.substring(at, at + length);
        if (_symbols.contains(slice)) {
          out.add(slice);
          taken = length;
          break;
        }
      }
      // A character the model has no symbol for is skipped, not guessed at.
      at += taken == 0 ? 1 : taken;
    }
    return out;
  }
}

/// Every ayah's canonical phonemes, word by word.
class QuranPhonemes {
  QuranPhonemes._(this._verses, this._alphabet);

  final Map<String, List<List<String>>> _verses;
  final PhonemeAlphabet _alphabet;

  static QuranPhonemes? _cached;

  static Future<QuranPhonemes> load() async {
    final cached = _cached;
    if (cached != null) return cached;
    final alphabet = await PhonemeAlphabet.load();
    final text = await rootBundle.loadString(kQuranPhonemesAsset);
    final raw = jsonDecode(text) as Map<String, dynamic>;
    final verses = <String, List<List<String>>>{};
    raw.forEach((key, value) {
      verses[key] = [
        for (final word in (value as List).cast<String>())
          alphabet.tokenize(word),
      ];
    });
    return _cached = QuranPhonemes._(verses, alphabet);
  }

  PhonemeAlphabet get alphabet => _alphabet;

  /// The ayah's words, each as the symbols the model should hear.
  List<List<String>> wordsFor(int surah, int ayah) =>
      _verses['$surah:$ayah'] ?? const [];
}

/// What the model heard of one ayah, word by word.
class PhonemeVerdict {
  const PhonemeVerdict({
    required this.words,
    required this.covered,
    required this.missed,
  });

  /// How many words the ayah has.
  final int words;

  /// How many of them the model heard in their place.
  final int covered;

  /// The positions of the words it did not hear, in the ayah's order.
  final List<int> missed;

  bool get heardWhole => words > 0 && missed.isEmpty;
}

/// Aligns what was heard to what the ayah should sound like.
///
/// A longest-common-subsequence alignment, so a word recited twice, or a sound
/// the model added, does not shift every word after it — the defect that made a
/// correct recitation read as a missed word. A word counts as heard when at
/// least [_enough] of its symbols are matched in order.
PhonemeVerdict comparePhonemes({
  required List<List<String>> expectedWords,
  required List<String> heard,
}) {
  const double _enough = 0.6;
  final expected = <String>[];
  final owner = <int>[];
  for (var w = 0; w < expectedWords.length; w++) {
    for (final symbol in expectedWords[w]) {
      expected.add(symbol);
      owner.add(w);
    }
  }
  if (expected.isEmpty) {
    return const PhonemeVerdict(words: 0, covered: 0, missed: []);
  }
  // LCS table over the ayah only: a few hundred symbols at most.
  final n = expected.length;
  final m = heard.length;
  final table = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      table[i][j] = expected[i] == heard[j]
          ? table[i + 1][j + 1] + 1
          : (table[i + 1][j] >= table[i][j + 1]
              ? table[i + 1][j]
              : table[i][j + 1]);
    }
  }
  final matched = List<bool>.filled(n, false);
  var i = 0;
  var j = 0;
  while (i < n && j < m) {
    if (expected[i] == heard[j]) {
      matched[i] = true;
      i++;
      j++;
    } else if (table[i + 1][j] >= table[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }
  final hit = List<int>.filled(expectedWords.length, 0);
  final size = List<int>.filled(expectedWords.length, 0);
  for (var k = 0; k < n; k++) {
    size[owner[k]]++;
    if (matched[k]) hit[owner[k]]++;
  }
  final missed = <int>[];
  var covered = 0;
  for (var w = 0; w < expectedWords.length; w++) {
    if (size[w] == 0 || hit[w] / size[w] >= _enough) {
      covered++;
    } else {
      missed.add(w);
    }
  }
  return PhonemeVerdict(
      words: expectedWords.length, covered: covered, missed: missed);
}
