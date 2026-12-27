/// Comparing what was recited against the ayah as written.
///
/// The recogniser writes bare Uthmani letters; the ayah in the app carries
/// tashkeel and Quranic marks. Both sides are reduced to the same letter form
/// before anything is compared, so a missing kasra is never counted as a
/// mistake, and a word is judged by the letters the child actually said.
///
/// The result is per word and deliberately plain: matched, missed, or said out
/// of order. There is no score out of ten and no verdict about tajwid: the
/// model cannot support either, and this is a child.
library;

/// What happened to one word of the ayah.
enum WordStatus {
  /// Heard, in the right place.
  matched,

  /// Not heard at all.
  missed,

  /// Heard, but not where it belongs in the ayah.
  outOfOrder,
}

class RecitationWord {
  const RecitationWord({
    required this.expected,
    required this.status,
    this.heard,
  });

  /// The word as the ayah writes it.
  final String expected;

  final WordStatus status;

  /// What the recogniser wrote for this word, when it heard something.
  final String? heard;
}

class RecitationScore {
  const RecitationScore(this.words);

  final List<RecitationWord> words;

  int get matched =>
      words.where((w) => w.status == WordStatus.matched).length;
  int get missed => words.where((w) => w.status == WordStatus.missed).length;
  int get outOfOrder =>
      words.where((w) => w.status == WordStatus.outOfOrder).length;

  /// The share of the ayah's words that were heard in place. Zero when the
  /// ayah has no words, so nothing divides by an empty ayah.
  double get accuracy => words.isEmpty ? 0 : matched / words.length;

  /// The ayah as heard, in the recogniser's own spelling, for the case where
  /// the comparison is unsure: the reader is shown what was heard rather than
  /// a guess at what he meant.
  String heardText() => words
      .map((w) => w.heard ?? '')
      .where((w) => w.isNotEmpty)
      .join(' ');
}

/// The letters only: no tashkeel, no Quranic annotation marks, no tatweel,
/// and the alef forms folded together, which is how the recogniser writes.
String recitationLetters(String text) {
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    // Harakat, tanween, shadda, sukun, the small high marks, the waqf marks
    // and the tatweel: all between U+064B and U+065F, U+0670, U+06D6..U+06ED.
    if ((rune >= 0x064B && rune <= 0x065F) ||
        rune == 0x0670 ||
        (rune >= 0x06D6 && rune <= 0x06ED) ||
        rune == 0x0640 ||
        rune == 0x061F ||
        rune == 0x060C ||
        rune == 0x06DD) {
      continue;
    }
    var c = rune;
    // أ إ آ ٱ -> ا
    if (c == 0x0623 || c == 0x0625 || c == 0x0622 || c == 0x0671) c = 0x0627;
    // ى -> ي, ة -> ه, ؤ -> و, ئ -> ي
    if (c == 0x0649) c = 0x064A;
    if (c == 0x0629) c = 0x0647;
    if (c == 0x0624) c = 0x0648;
    if (c == 0x0626) c = 0x064A;
    buffer.writeCharCode(c);
  }
  return buffer.toString();
}

List<String> _words(String text) => recitationLetters(text)
    .split(RegExp(r'\s+'))
    .where((w) => w.trim().isNotEmpty)
    .toList();

/// Compare one ayah against what was heard.
RecitationScore scoreRecitation({
  required String ayah,
  required String heard,
}) {
  final expected = _words(ayah);
  final said = _words(heard);
  if (expected.isEmpty) return const RecitationScore([]);

  // Longest common subsequence over the two word lists: a word matched in
  // order is kept, and everything left over is looked at on its own.
  final n = expected.length;
  final m = said.length;
  final lcs = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      lcs[i][j] = expected[i] == said[j]
          ? lcs[i + 1][j + 1] + 1
          : (lcs[i + 1][j] >= lcs[i][j + 1]
              ? lcs[i + 1][j]
              : lcs[i][j + 1]);
    }
  }

  final pairs = <int, int>{}; // expected index -> heard index
  var i = 0;
  var j = 0;
  while (i < n && j < m) {
    if (expected[i] == said[j]) {
      pairs[i] = j;
      i++;
      j++;
    } else if (lcs[i + 1][j] >= lcs[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }

  final matchedHeard = pairs.values.toSet();
  final words = <RecitationWord>[];
  for (var k = 0; k < n; k++) {
    final hit = pairs[k];
    if (hit != null) {
      words.add(RecitationWord(
          expected: expected[k],
          status: WordStatus.matched,
          heard: said[hit]));
      continue;
    }
    // Not in place. If the word was said somewhere else, it is out of order
    // rather than missing; otherwise it was not heard.
    var elsewhere = -1;
    for (var t = 0; t < m; t++) {
      if (!matchedHeard.contains(t) && said[t] == expected[k]) {
        elsewhere = t;
        break;
      }
    }
    words.add(RecitationWord(
      expected: expected[k],
      status: elsewhere >= 0 ? WordStatus.outOfOrder : WordStatus.missed,
      heard: elsewhere >= 0 ? said[elsewhere] : null,
    ));
    if (elsewhere >= 0) matchedHeard.add(elsewhere);
  }
  return RecitationScore(words);
}

/// Whether what was heard is this ayah, when the ayah is the only thing the
/// model is asked about.
///
/// One ayah at a time is the honest unit for this model: asked about a whole
/// page it answers with a partial transcript that mixes ayat, but asked about
/// one ayah it either hears it or does not. The test is coverage — how much of
/// this ayah's own words came back in order — not a score out of ten.
class AyahMatch {
  const AyahMatch({required this.matched, required this.covered, required this.total});

  /// True when the ayah was heard well enough to count as recited.
  final bool matched;

  /// Words of the ayah that came back in order.
  final int covered;

  /// Words in the ayah.
  final int total;

  int get percent => total == 0 ? 0 : ((covered * 100) / total).round();
}

/// The share of an ayah's words that must come back in order for the ayah to
/// count as recited, on the sound-by-sound listener.
const double kAyahCoverage = 0.8;

/// The same share for the letters path, which is the one that runs while the
/// new listener is down. Half: this model writes bare letters and drops what
/// it is unsure of, and at four in five a correct recitation of a three-word
/// ayah was being told it had missed a word. A different ayah still gets
/// nowhere near half.
const double kLettersCoverage = 0.5;

AyahMatch matchAyah({required String ayah, required String heard}) {
  final score = scoreRecitation(ayah: ayah, heard: heard);
  final total = score.words.length;
  if (total == 0) return const AyahMatch(matched: false, covered: 0, total: 0);
  final covered = score.matched;
  return AyahMatch(
    matched: covered / total >= kLettersCoverage,
    covered: covered,
    total: total,
  );
}
