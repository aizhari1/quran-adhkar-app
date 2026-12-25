// The per-word comparison, against ayah text that is known: the model is not
// involved here, so this is the part of the recitation feature that can be
// checked without a microphone.
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/features/recitation/data/recitation_scorer.dart';

void main() {
  const fatiha1 = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';

  test('every word heard in place', () {
    final score = scoreRecitation(
        ayah: fatiha1, heard: 'بسم الله الرحمن الرحيم');
    expect(score.words.length, 4);
    expect(score.matched, 4);
    expect(score.missed, 0);
    expect(score.outOfOrder, 0);
    expect(score.accuracy, 1.0);
  });

  test('a word that was not said is missed, and only that word', () {
    final score =
        scoreRecitation(ayah: fatiha1, heard: 'بسم الله الرحيم');
    expect(score.matched, 3);
    expect(score.missed, 1);
    expect(score.words[2].status, WordStatus.missed);
    expect(score.words[2].heard, isNull);
  });

  test('a word said in the wrong place is out of order, not missed', () {
    final score = scoreRecitation(
        ayah: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
        heard: 'الحمد رب لله العالمين');
    expect(score.missed, 0);
    expect(score.outOfOrder, 1);
    expect(score.matched, 3);
  });

  test('tashkeel and the alef forms never change a match', () {
    final score = scoreRecitation(
        ayah: 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
        heard: 'اياك نعبد واياك نستعين');
    expect(score.matched, 4);
    expect(score.accuracy, 1.0);
  });

  test('an empty ayah scores nothing rather than dividing by zero', () {
    expect(scoreRecitation(ayah: '', heard: 'بسم الله').accuracy, 0);
  });

  test('nothing heard leaves every word missed', () {
    final score = scoreRecitation(ayah: fatiha1, heard: '');
    expect(score.missed, 4);
    expect(score.matched, 0);
  });
}
