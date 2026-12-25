/// One ayah, as one value: its surah, its number, and its text together.
///
/// The share card used to take the text and the reference as two separate
/// strings, and they could disagree — the card would then show one ayah with
/// another ayah's citation, which is the worst mistake this app could put in
/// someone's hands. Here the reference is derived from the same surah and
/// number that the text came with, so the two cannot be separated.
library;

import '../../../core/format/arabic_numbers.dart';
import 'surah_metadata.dart';

class ShareAyah {
  const ShareAyah({
    required this.surah,
    required this.ayah,
    required this.text,
  });

  final int surah;
  final int ayah;
  final String text;

  /// «البقرة ٢٨٢» — always from [surah] and [ayah], never from the caller.
  String get reference =>
      '${surahByNumber(surah).nameArabic} ${arabicDigits(ayah)}';

  /// The route that carries this ayah to the share screen. The reference is not
  /// in the URL: the screen derives it from the same numbers as the text.
  String get route => '/ayahimage'
      '?s=$surah&a=$ayah&t=${Uri.encodeComponent(text)}';
}
