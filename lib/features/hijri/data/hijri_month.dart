import 'package:jhijri/jHijri.dart';

/// The Hijri month, read from the same Umm al-Qura calendar the app already
/// uses for Ramadan and the two Eids.
///
/// Nothing here is computed with arithmetic: every day is asked of [JHijri],
/// so a month that runs twenty-nine days one year and thirty the next comes out
/// right without a table to keep up to date. The only arithmetic is the search
/// that finds where a month begins.
const List<String> hijriMonthNames = [
  'محرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];

/// Weekday names, Sunday first, matching [DateTime.weekday] through
/// [_weekdayIndex].
const List<String> hijriWeekdayNames = [
  'الأحد',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
];

/// Sunday is the first column, so a Sunday falls in column zero.
int weekdayColumn(DateTime date) => date.weekday % 7;

/// A calendar day that carries both its dates.
class HijriDay {
  const HijriDay({
    required this.date,
    required this.day,
    required this.month,
    required this.year,
  });

  /// Midnight UTC on the Gregorian day, so adding a day never crosses a
  /// daylight-saving hour.
  final DateTime date;
  final int day;
  final int month;
  final int year;

  String get monthName => hijriMonthNames[month - 1];
  String get weekdayName => hijriWeekdayNames[weekdayColumn(date)];
}

int _monthIndex(int year, int month) => year * 12 + (month - 1);

HijriDay hijriOf(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day);
  final hijri = JHijri(fDate: day);
  return HijriDay(
    date: day,
    day: hijri.day,
    month: hijri.month,
    year: hijri.year,
  );
}

/// An estimate within a few weeks of the month's first day, from the mean
/// length of a Hijri month. The exact day is then found by walking, which is
/// what keeps this honest: the estimate only decides where the walk starts.
DateTime _estimate(int year, int month) {
  final anchor = hijriOf(DateTime.utc(2000, 1, 1));
  final months = _monthIndex(year, month) - _monthIndex(anchor.year, anchor.month);
  final days = (months * 29.530588).round();
  return anchor.date.add(Duration(days: days));
}

/// The Gregorian date of the first day of a Hijri month.
DateTime firstDayOfHijriMonth(int year, int month) {
  final target = _monthIndex(year, month);
  var date = _estimate(year, month);
  for (var i = 0; i < 400; i++) {
    final index = _monthIndex(hijriOf(date).year, hijriOf(date).month);
    if (index == target) break;
    date = date.add(Duration(days: index < target ? 1 : -1));
  }
  while (true) {
    final previous = date.subtract(const Duration(days: 1));
    final index = _monthIndex(hijriOf(previous).year, hijriOf(previous).month);
    if (index == target) {
      date = previous;
    } else {
      break;
    }
  }
  return date;
}

/// Every day of a Hijri month, in order, each with its Gregorian date.
List<HijriDay> daysOfHijriMonth(int year, int month) {
  final target = _monthIndex(year, month);
  final days = <HijriDay>[];
  var date = firstDayOfHijriMonth(year, month);
  for (var i = 0; i < 31; i++) {
    final day = hijriOf(date);
    if (_monthIndex(day.year, day.month) != target) break;
    days.add(day);
    date = date.add(const Duration(days: 1));
  }
  return days;
}

/// The month a date falls in, as a pair.
({int year, int month}) hijriMonthOf(DateTime date) {
  final day = hijriOf(date);
  return (year: day.year, month: day.month);
}

/// The month that comes after (or before) another, rolling the year over.
({int year, int month}) stepHijriMonth(({int year, int month}) month, int by) {
  final index = _monthIndex(month.year, month.month) + by;
  return (year: index ~/ 12, month: index % 12 + 1);
}

/// An occasion on a Hijri day, as the reader would name it.
///
/// Only days that are agreed on are here: the first of Ramadan and of Shawwal,
/// the tenth of Dhul-Hijjah, Arafah, Ashura with Tasu'a, the new year, and the
/// white days. Nothing is placed on a day by guesswork, which is why the last
/// ten nights are not labelled with a night of power date.
String? occasionOn(int month, int day) {
  switch (month) {
    case 1:
      if (day == 1) return 'رأس السنة الهجرية';
      if (day == 9) return 'تاسوعاء';
      if (day == 10) return 'عاشوراء';
    case 9:
      if (day == 1) return 'بداية رمضان';
    case 10:
      if (day == 1) return 'عيد الفطر';
    case 12:
      if (day == 9) return 'يوم عرفة';
      if (day == 10) return 'عيد الأضحى';
  }
  if (day >= 13 && day <= 15) return 'الأيام البيض';
  return null;
}

/// What the day means for fasting, when it means anything.
String? fastingNoteOn(int month, int day) {
  if (month == 9) return 'صيام رمضان';
  if (month == 10 && day == 1) return 'يوم عيد، لا يُصام';
  if (month == 12 && day == 10) return 'يوم عيد، لا يُصام';
  if (month == 12 && day == 9) return 'يُسنّ صيامه لغير الحاج';
  if (month == 1 && (day == 9 || day == 10)) return 'يُسنّ صيامه';
  if (day >= 13 && day <= 15) return 'يُسنّ صيامها';
  return null;
}

/// One row in the month's occasion list.
class HijriOccasion {
  const HijriOccasion({required this.title, required this.days, this.note});

  final String title;

  /// The days of the month it covers, in order. A run of days (the white days)
  /// is one entry with three days rather than three entries.
  final List<int> days;
  final String? note;

  String get dayLabel => days.length == 1
      ? '${days.first}'
      : '${days.first}–${days.last}';
}

/// The occasions of a month, in calendar order, with consecutive runs of the
/// same occasion folded into one entry.
List<HijriOccasion> occasionsOfMonth(int year, int month) {
  final days = daysOfHijriMonth(year, month);
  final occasions = <HijriOccasion>[];
  String? previousTitle;
  for (final day in days) {
    final title = occasionOn(month, day.day);
    if (title == null) {
      previousTitle = null;
      continue;
    }
    // In Ramadan the white days are already fast days, so telling the reader
    // they are recommended would be noise on a list where every day is one.
    final note = (month == 9 && title == 'الأيام البيض')
        ? null
        : fastingNoteOn(month, day.day);
    if (title == previousTitle && occasions.isNotEmpty) {
      final last = occasions.removeLast();
      occasions.add(HijriOccasion(
        title: last.title,
        days: [...last.days, day.day],
        note: last.note,
      ));
    } else {
      occasions.add(HijriOccasion(title: title, days: [day.day], note: note));
    }
    previousTitle = title;
  }
  return occasions;
}
