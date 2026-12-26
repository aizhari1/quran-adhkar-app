/// Repairs the one systematic defect in the bundled mushaf text.
///
/// The dataset writes an open fathatan followed by an alef or alef maksura as
/// two tokens — "هُدࣰ ى" instead of "هُدࣰى" — in 2,123 places. Read as separate
/// words, the reader breaks the word across two lines, which no printed mushaf
/// does and which looks broken on the page. Joining them restores the spelling
/// the rest of the text already uses.
const String _openFathatan = '\u08F0';

/// The orphaned alef or alef maksura, with any pause mark riding on it.
final RegExp _tail =
    RegExp(r'^[\u0627\u0649][\u0610-\u061A\u06D6-\u06ED\u200F]*$');

String joinBrokenWords(String text) {
  if (!text.contains(_openFathatan)) return text;
  final words = text.split(' ');
  final out = <String>[];
  for (final word in words) {
    if (out.isNotEmpty &&
        _tail.hasMatch(word) &&
        out.last.endsWith(_openFathatan)) {
      out[out.length - 1] = out.last + word;
    } else {
      out.add(word);
    }
  }
  return out.join(' ');
}
