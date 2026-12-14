/// The normalisation every Arabic search in this app compares on.
///
/// Diacritics and the letter shapes a reader leaves out when typing are dropped,
/// so «الرحمن» finds «ٱلرَّحۡمَٰنِ» and «صلاه» finds «الصلاة». The Quran search and
/// the hadith search share this one function, so a query that finds a verse finds
/// a narration written the same way.
///
/// It is a single pass over the code units rather than a chain of replacements:
/// the hadith search runs it over 34,532 narrations before it can answer, and a
/// chain of forty `replaceAll` calls would take seconds on a phone.
library;

const int _hamza = 0x0621;

/// Marks that carry no letter: harakat, Quranic annotation signs, the dagger
/// alif and tatweel.
bool _isMark(int c) {
  if (c >= 0x064B && c <= 0x0658) return true;
  if (c == 0x0670 || c == 0x0640) return true;
  if (c >= 0x06D6 && c <= 0x06DC) return true;
  if (c >= 0x06DF && c <= 0x06E4) return true;
  if (c == 0x06E7 || c == 0x06E8) return true;
  if (c >= 0x06EA && c <= 0x06ED) return true;
  return false;
}

/// Letters people write as one shape: every alef becomes bare alef, alef
/// maqsura becomes yeh, teh marbuta becomes heh, and the hamza seats become
/// their carriers.
int _fold(int c) {
  switch (c) {
    case 0x0671: // ٱ
    case 0x0622: // آ
    case 0x0623: // أ
    case 0x0625: // إ
      return 0x0627; // ا
    case 0x0649: // ى
      return 0x064A; // ي
    case 0x0629: // ة
      return 0x0647; // ه
    case 0x0624: // ؤ
      return 0x0648; // و
    case 0x0626: // ئ
      return 0x064A; // ي
  }
  return c;
}

/// The searchable form of [input]. Only ever used for comparing and locating,
/// never for display: what a reader sees is always the source's own text.
String plainArabic(String input) {
  final out = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final c = input.codeUnitAt(i);
    if (c == _hamza) continue;
    if (_isMark(c)) continue;
    out.writeCharCode(_fold(c));
  }
  return out.toString();
}
