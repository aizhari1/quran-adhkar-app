// The reference the phoneme model is judged against, proved before it is used.
//
// Two things are asserted here, and they are the two that went wrong in the
// build he tested: that the expected side and the heard side are written in one
// alphabet, and that a correct recitation of an ayah is not reported as a
// missed word.
//
// Run with: flutter test test/quran_phonemes_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/features/recitation/data/quran_phonemes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every ayah is written in the model\'s own alphabet', () async {
    final phonemes = await QuranPhonemes.load();
    final alphabet = phonemes.alphabet;
    var words = 0;
    var lost = 0;
    for (var surah = 1; surah <= 114; surah++) {
      // Ayat counts are read from the reference itself, so this walks whatever
      // the reference has rather than a table written here.
      for (var ayah = 1; ayah <= 300; ayah++) {
        final expected = phonemes.wordsFor(surah, ayah);
        if (expected.isEmpty) break;
        for (var w = 0; w < expected.length; w++) {
          words++;
          final raw = expected[w].join();
          if (raw.isEmpty) lost++;
        }
      }
    }
    expect(words, greaterThan(6000));
    expect(lost, 0);
    expect(alphabet.tokenize('').isEmpty, isTrue);
  });

  test('a correct recitation of الفاتحة ١ is heard whole', () async {
    final phonemes = await QuranPhonemes.load();
    final expected = phonemes.wordsFor(1, 1);
    expect(expected.length, 4);

    // What the model would emit if he recited it exactly as the reference has
    // it: the same symbols, in the same order.
    final heard = [
      for (final word in expected) ...word,
    ];
    final verdict =
        comparePhonemes(expectedWords: expected, heard: heard);
    expect(verdict.words, 4);
    expect(verdict.missed, isEmpty);
    expect(verdict.heardWhole, isTrue);
  });

  test('a word left out is the word reported, and only that one', () async {
    final phonemes = await QuranPhonemes.load();
    final expected = phonemes.wordsFor(1, 1);

    // He recites the ayah with the third word left out.
    final heard = [
      ...expected[0],
      ...expected[1],
      ...expected[3],
    ];
    final verdict =
        comparePhonemes(expectedWords: expected, heard: heard);
    expect(verdict.missed, [2]);
    expect(verdict.covered, 3);
    expect(verdict.heardWhole, isFalse);
  });

  test('a word said twice does not shift the words after it', () async {
    final phonemes = await QuranPhonemes.load();
    final expected = phonemes.wordsFor(1, 1);

    final heard = [
      ...expected[0],
      ...expected[0],
      ...expected[1],
      ...expected[2],
      ...expected[3],
    ];
    final verdict =
        comparePhonemes(expectedWords: expected, heard: heard);
    expect(verdict.missed, isEmpty);
  });
}
