// A reading that stops after the first ayah is the bug he reported: this is
// the rule that decides where it goes next, checked on its own.
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/features/quran/data/playback_order.dart';

void main() {
  test('a clip in the middle of a passage moves to the next ayah', () {
    expect(ayahIndexAfterClip(0, 7), 1);
    expect(ayahIndexAfterClip(1, 7), 2);
    expect(ayahIndexAfterClip(5, 7), 6);
  });

  test('the last clip ends the reading instead of wrapping', () {
    expect(ayahIndexAfterClip(6, 7), isNull);
  });

  test('a passage of one ayah ends after it', () {
    expect(ayahIndexAfterClip(0, 1), isNull);
  });

  test('an empty passage has nowhere to go', () {
    expect(ayahIndexAfterClip(0, 0), isNull);
  });

  test('three ayahs are walked in order, then it stops', () {
    var index = 0;
    final walked = <int>[];
    for (var i = 0; i < 5; i++) {
      final next = ayahIndexAfterClip(index, 3);
      if (next == null) break;
      index = next;
      walked.add(index);
    }
    expect(walked, [1, 2]);
  });
}
