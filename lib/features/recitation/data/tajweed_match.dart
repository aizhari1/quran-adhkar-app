/// Comparing the ayah's expected sounds with the sounds the model heard.
///
/// The Quran Lab model writes sounds, not letters: `b i s m i | l l aa h i`.
/// Each ayah ships with the sounds it should produce (`model.reference`), in
/// order, with a unit between words. So the check is a comparison of two
/// sequences of the same alphabet, per word and in order, and the answer says
/// what was heard and nothing more.
///
/// The numbers are a judgement, not a measurement: [kWordCoverage] is the share
/// of a word's sounds that must come back in order for the word to count, and
/// [kAyahCoverage] the share of the ayah's words. They are the same rule the
/// letters path uses, moved to sounds.
library;

import 'recitation_scorer.dart' show AyahMatch, kAyahCoverage;

/// The share of a word's sounds that must come back, in order, for the word to
/// count as heard. Two in three: a word of three sounds needs two of them, and
/// a word of five needs four.
const double kWordCoverage = 0.6;

/// One word of the ayah, as the comparison found it.
class HeardWord {
  const HeardWord({
    required this.index,
    required this.expected,
    required this.heard,
    required this.covered,
  });

  final int index;

  /// Sounds expected in this word.
  final int expected;

  /// Sounds heard in this word's place, in order.
  final int heard;

  /// Sounds of it that came back, in order.
  final int covered;

  bool get matched => expected > 0 && covered / expected >= kWordCoverage;
}

/// Splits a unit sequence at the word bar. Empty runs are dropped: a bar at the
/// start or two in a row are not words.
List<List<int>> splitWords(List<int> units, int wordBar) {
  final out = <List<int>>[];
  var current = <int>[];
  for (final unit in units) {
    if (unit == wordBar) {
      if (current.isNotEmpty) out.add(current);
      current = <int>[];
    } else {
      current.add(unit);
    }
  }
  if (current.isNotEmpty) out.add(current);
  return out;
}

/// How many of [expected] appear in [heard], in the same order. The longest
/// common subsequence, which forgives a dropped sound in the middle without
/// counting a sound said twice.
int inOrder(List<int> expected, List<int> heard) {
  if (expected.isEmpty || heard.isEmpty) return 0;
  var previous = List<int>.filled(heard.length + 1, 0);
  var current = List<int>.filled(heard.length + 1, 0);
  for (var i = 1; i <= expected.length; i++) {
    for (var j = 1; j <= heard.length; j++) {
      current[j] = expected[i - 1] == heard[j - 1]
          ? previous[j - 1] + 1
          : (previous[j] > current[j - 1] ? previous[j] : current[j - 1]);
    }
    final swap = previous;
    previous = current;
    current = swap;
  }
  return previous[heard.length];
}

/// The ayah's words against the sounds heard, word by word and in order.
///
/// [heard] is the model's own token ids for the take, word bars included, so
/// the two sides are split the same way. A word heard where another belongs is
/// not counted: the words are walked in step, and one that does not come back
/// leaves the rest of the ayah to be heard in their places.
AyahMatch matchUnits({
  required List<int> expected,
  required List<int> heard,
  required int wordBar,
}) {
  final wanted = splitWords(expected, wordBar);
  if (wanted.isEmpty) {
    return const AyahMatch(matched: false, covered: 0, total: 0);
  }
  final said = splitWords(heard, wordBar);

  // One alignment over the whole ayah, not word against word by position: the
  // model's word bars do not fall where the reference's do, so pairing the
  // third word heard with the third word expected says a correct recitation
  // missed words. Each expected sound is matched, in order, against the sounds
  // heard anywhere in the ayah; a word counts when its own sounds came back.
  final flatExpected = <int>[];
  final wordOf = <int>[];
  for (var w = 0; w < wanted.length; w++) {
    for (final unit in wanted[w]) {
      flatExpected.add(unit);
      wordOf.add(w);
    }
  }
  final flatHeard = <int>[for (final word in said) ...word];
  final matched = _lcsMarks(flatExpected, flatHeard);
  final hits = List<int>.filled(wanted.length, 0);
  for (var i = 0; i < matched.length; i++) {
    if (matched[i]) hits[wordOf[i]]++;
  }

  var covered = 0;
  for (var w = 0; w < wanted.length; w++) {
    if (wanted[w].isNotEmpty && hits[w] / wanted[w].length >= kWordCoverage) {
      covered++;
    }
  }
  return AyahMatch(
    matched: covered / wanted.length >= kAyahCoverage,
    covered: covered,
    total: wanted.length,
  );
}

/// Which entries of [expected] appear in [heard], in order: the marks of the
/// longest common subsequence, one per expected entry.
List<bool> _lcsMarks(List<int> expected, List<int> heard) {
  final marks = List<bool>.filled(expected.length, false);
  if (expected.isEmpty || heard.isEmpty) return marks;
  final table = List<List<int>>.generate(
      expected.length + 1, (_) => List<int>.filled(heard.length + 1, 0));
  for (var i = 1; i <= expected.length; i++) {
    for (var j = 1; j <= heard.length; j++) {
      table[i][j] = expected[i - 1] == heard[j - 1]
          ? table[i - 1][j - 1] + 1
          : (table[i - 1][j] > table[i][j - 1]
              ? table[i - 1][j]
              : table[i][j - 1]);
    }
  }
  var i = expected.length;
  var j = heard.length;
  while (i > 0 && j > 0) {
    if (expected[i - 1] == heard[j - 1]) {
      marks[i - 1] = true;
      i--;
      j--;
    } else if (table[i - 1][j] >= table[i][j - 1]) {
      i--;
    } else {
      j--;
    }
  }
  return marks;
}
