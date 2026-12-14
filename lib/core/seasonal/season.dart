import 'package:flutter/material.dart';
import 'package:jhijri/jHijri.dart';

/// A season the app can wear.
///
/// The season changes the palette and the motif, never the content: the Quran,
/// the hadith and the adhkar read exactly the same in Ramadan as they do in
/// Rajab. Nothing here touches a text.
enum SeasonKind { ramadan, eidFitr, dhulHijjah, arafah, eidAdha, ashura, newYear }

/// The colours a season paints with. Only these move; everything else in the
/// palette stays where it is, which is what keeps a season a coat of paint
/// rather than a redesign.
class SeasonPalette {
  const SeasonPalette({
    required this.paperTop,
    required this.paperMid,
    required this.paperBottom,
    required this.accent,
    required this.accentDark,
    required this.gold,
    required this.goldLight,
    required this.sand,
    required this.motif,
  });

  final Color paperTop;
  final Color paperMid;
  final Color paperBottom;
  final Color accent;
  final Color accentDark;
  final Color gold;
  final Color goldLight;
  final Color sand;
  final Color motif;
}

class Season {
  const Season({
    required this.kind,
    required this.name,
    required this.caption,
    required this.palette,
  });

  final SeasonKind kind;

  /// The occasion, in the words a reader would use.
  final String name;

  /// What the switch in settings says it is showing, e.g. «رمضان ١٤٤٧».
  final String caption;

  final SeasonPalette palette;
}

// Ramadan is a month of nights: a cooler, deeper ground with the gold kept for
// the ornament. The Eids are mornings: warm paper, a lighter accent.
const SeasonPalette _ramadanPalette = SeasonPalette(
  paperTop: Color(0xFFF2F1EA),
  paperMid: Color(0xFFEDEDE4),
  paperBottom: Color(0xFFE2E4DA),
  accent: Color(0xFF2F4A5C),
  accentDark: Color(0xFF243A48),
  gold: Color(0xFF9C7A2E),
  goldLight: Color(0xFFC9A24A),
  sand: Color(0xFFCFD2C6),
  motif: Color(0x162F4A5C),
);

const SeasonPalette _eidPalette = SeasonPalette(
  paperTop: Color(0xFFFFF9EC),
  paperMid: Color(0xFFFDF3DE),
  paperBottom: Color(0xFFF6E8CC),
  accent: Color(0xFF4C6B3C),
  accentDark: Color(0xFF3A5330),
  gold: Color(0xFFB0801F),
  goldLight: Color(0xFFD9AE4E),
  sand: Color(0xFFE0CFA8),
  motif: Color(0x18B0801F),
);

const SeasonPalette _dhulHijjahPalette = SeasonPalette(
  paperTop: Color(0xFFFBF6EC),
  paperMid: Color(0xFFF7EFE0),
  paperBottom: Color(0xFFEFE2CB),
  accent: Color(0xFF6A5230),
  accentDark: Color(0xFF524026),
  gold: Color(0xFFA97C2A),
  goldLight: Color(0xFFCFA653),
  sand: Color(0xFFDCCDB0),
  motif: Color(0x16A97C2A),
);

const SeasonPalette _muharramPalette = SeasonPalette(
  paperTop: Color(0xFFF6F4EF),
  paperMid: Color(0xFFF1EEE7),
  paperBottom: Color(0xFFE7E3D8),
  accent: Color(0xFF4A4A56),
  accentDark: Color(0xFF3A3A44),
  gold: Color(0xFF8F7A45),
  goldLight: Color(0xFFB8A167),
  sand: Color(0xFFD6D2C6),
  motif: Color(0x164A4A56),
);

const String _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

String _digits(int value) => value
    .toString()
    .split('')
    .map((d) => _arabicDigits[int.parse(d)])
    .join();

/// Which season a given day falls in, read from the Umm al-Qura calendar.
///
/// The test is on the Hijri date itself rather than on a range of Gregorian
/// dates, so a month that runs 29 days in one year and 30 in another is right
/// without any arithmetic here. Returns null when no occasion is on.
Season? seasonFor(DateTime date) {
  final hijri = JHijri(fDate: date);
  final month = hijri.month;
  final day = hijri.day;
  final year = _digits(hijri.year);

  // Ramadan, the whole month.
  if (month == 9) {
    return Season(
      kind: SeasonKind.ramadan,
      name: 'رمضان',
      caption: 'رمضان $year',
      palette: _ramadanPalette,
    );
  }

  // Eid al-Fitr, the first of Shawwal.
  if (month == 10 && day == 1) {
    return Season(
      kind: SeasonKind.eidFitr,
      name: 'عيد الفطر',
      caption: 'عيد الفطر $year',
      palette: _eidPalette,
    );
  }

  // The ten days of Dhul-Hijjah, with Arafah and the Adha named on their own
  // days. Checked before the plain window so the named days win.
  if (month == 12) {
    if (day == 10) {
      return Season(
        kind: SeasonKind.eidAdha,
        name: 'عيد الأضحى',
        caption: 'عيد الأضحى $year',
        palette: _eidPalette,
      );
    }
    if (day == 9) {
      return Season(
        kind: SeasonKind.arafah,
        name: 'يوم عرفة',
        caption: 'عرفة $year',
        palette: _dhulHijjahPalette,
      );
    }
    if (day >= 1 && day <= 8) {
      return Season(
        kind: SeasonKind.dhulHijjah,
        name: 'عشر ذي الحجة',
        caption: 'عشر ذي الحجة $year',
        palette: _dhulHijjahPalette,
      );
    }
  }

  // Muharram: the new year on the first, Ashura with Tasu'a on the ninth and
  // tenth.
  if (month == 1) {
    if (day == 1) {
      return Season(
        kind: SeasonKind.newYear,
        name: 'رأس السنة الهجرية',
        caption: 'رأس السنة $year',
        palette: _muharramPalette,
      );
    }
    if (day == 9 || day == 10) {
      return Season(
        kind: SeasonKind.ashura,
        name: 'عاشوراء',
        caption: 'عاشوراء $year',
        palette: _muharramPalette,
      );
    }
  }

  return null;
}
