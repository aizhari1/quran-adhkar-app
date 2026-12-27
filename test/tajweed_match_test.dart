// The sound-by-sound comparison: the ayah's expected units against the units
// the model heard. Pure lists, so it is checked without a phone or a model.
//
// Run with: flutter test test/tajweed_match_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/features/recitation/data/tajweed_match.dart';

// A stand-in vocabulary: 1 = b, 2 = i, 3 = s, 4 = m, 5 = l, 6 = aa, 7 = h, 9 = word bar.
const int bar = 9;

void main() {
  test('words split at the bar and drop empty runs', () {
    expect(splitWords(<int>[bar, 1, 2, bar, bar, 3, bar], bar),
        <List<int>>[
          <int>[1, 2],
          <int>[3],
        ]);
  });

  test('a sound said twice is not counted twice', () {
    expect(inOrder(<int>[1, 2, 3], <int>[1, 1, 2, 3]), 3);
    expect(inOrder(<int>[1, 2, 3], <int>[1, 2]), 2);
    expect(inOrder(<int>[1, 2, 3], <int>[3, 2, 1]), 1);
  });

  test('an ayah heard word for word counts as recited', () {
    final match = matchUnits(
      expected: <int>[1, 2, bar, 3, 4, bar, 5, 6, 7],
      heard: <int>[1, 2, bar, 3, 4, bar, 5, 6, 7],
      wordBar: bar,
    );
    expect(match.covered, 3);
    expect(match.total, 3);
    expect(match.matched, isTrue);
  });

  test('one word of four missing does not count as the whole ayah', () {
    // Four words, one of them not heard: three in four is under the 80% rule.
    final match = matchUnits(
      expected: <int>[1, 2, bar, 3, 4, bar, 5, 6, bar, 7, 1],
      heard: <int>[1, 2, bar, 3, 4, bar, 5, 6, bar, 8, 8],
      wordBar: bar,
    );
    expect(match.covered, 3);
    expect(match.total, 4);
    expect(match.matched, isFalse);
  });

  test('the model\'s word bars do not have to fall where the ayah\'s do', () {
    // Heard as one run of sounds, the ayah written as three words: pairing by
    // position made this one word of three, which is the bug he hit.
    final match = matchUnits(
      expected: <int>[1, 2, bar, 3, 4, bar, 5, 6],
      heard: <int>[1, 2, 3, 4, 5, 6],
      wordBar: bar,
    );
    expect(match.covered, 3);
    expect(match.total, 3);
    expect(match.matched, isTrue);
  });

  test('a different ayah gets nowhere near the rule', () {
    final match = matchUnits(
      expected: <int>[1, 2, bar, 3, 4, bar, 5, 6],
      heard: <int>[7, 7, bar, 8, 8, bar, 8, 8],
      wordBar: bar,
    );
    expect(match.covered, 0);
    expect(match.matched, isFalse);
  });

  test('nothing heard is no words covered, not an error', () {
    final match = matchUnits(expected: <int>[1, 2, bar, 3], heard: <int>[], wordBar: bar);
    expect(match.covered, 0);
    expect(match.total, 2);
    expect(match.matched, isFalse);
  });

  test('an empty ayah is not recited and does not divide by zero', () {
    final match = matchUnits(expected: <int>[], heard: <int>[1, 2], wordBar: bar);
    expect(match.total, 0);
    expect(match.matched, isFalse);
  });
}
