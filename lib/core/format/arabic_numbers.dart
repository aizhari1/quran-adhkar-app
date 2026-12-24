import '../time/city_clock.dart';
/// Arabic-Indic digit helpers.
///
/// Latin digits mixed with AM/PM, slashes or a degree sign get reordered by the
/// bidi algorithm inside an RTL paragraph, which is how "11:50 AM" turned into
/// "AM 50:11" and "136.1°" into "1.136°". Arabic-Indic digits with an Arabic
/// meridiem stay in reading order, so every number the user reads is formatted
/// through here.
const List<String> _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

/// Converts every Latin digit in [value] to its Arabic-Indic form.
String arabicDigits(Object? value) {
  final text = value?.toString() ?? '';
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    if (rune >= 0x30 && rune <= 0x39) {
      buffer.write(_arabicDigits[rune - 0x30]);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// ٣٤٬٥٣٢ — a count with the Arabic thousands separator, so a total of six
/// books reads as a number instead of a run of digits.
String arabicThousands(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('٬');
    buffer.write(digits[i]);
  }
  return arabicDigits(buffer.toString());
}

/// Turns Arabic-Indic digits back into Latin ones, for parsing what a reader
/// typed into a number field. Anything that is not an Arabic-Indic digit is
/// left alone.
String arabicToLatinDigits(String value) {
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final index = _arabicDigits.indexOf(String.fromCharCode(rune));
    buffer.write(index >= 0 ? index : String.fromCharCode(rune));
  }
  return buffer.toString();
}

/// ٥:٠٩ ص / ١١:٥٠ م
///
/// The digits are wrapped in a left-to-right isolate: Arabic-Indic digits are
/// "Arabic Number" runs, so a plain colon between them is resolved by the bidi
/// algorithm as RTL and the hour and minute swap places (٠٩:٥ instead of ٥:٠٩).
String formatTimeArabic(DateTime time, {String? timeZone}) {
  if (timeZone != null) time = wallClock(time, timeZone);
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final meridiem = time.hour < 12 ? 'ص' : 'م';
  // The meridiem goes inside the isolate with the digits: outside it, an RTL
  // paragraph puts ص before the time, and «ص ٥:١٠» is not how a time is read.
  return '\u2066${arabicDigits(hour)}:${arabicDigits(minute)} $meridiem\u2069';
}

const List<String> _weekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

const List<String> _months = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// السبت ١٢ ديسمبر ٢٠٢٦
String formatDateArabic(DateTime date) =>
    '${_weekdays[date.weekday - 1]} ${arabicDigits(date.day)} '
    '${_months[date.month - 1]} ${arabicDigits(date.year)}';

/// ٢٣ ديسمبر ٢٠٢٦ — the same date without the weekday in front of it.
String formatDayMonthArabic(DateTime date) =>
    '${arabicDigits(date.day)} ${_months[date.month - 1]} '
    '${arabicDigits(date.year)}';

/// ١٣٦٫١°
String formatDegreesArabic(double degrees) =>
    '\u2066${arabicDigits(degrees.toStringAsFixed(1)).replaceAll('.', '٫')}°\u2069';

/// Arabic counts one, two, few and many differently, so a countdown reads
/// naturally: دقيقة، دقيقتان، ٥ دقائق، ٥٨ دقيقة.
String _arabicUnit(int n, String one, String two, String few, String many) {
  if (n == 1) return one;
  if (n == 2) return two;
  final digits = '\u2066${arabicDigits(n)}\u2069';
  if (n >= 3 && n <= 10) return '$digits $few';
  return '$digits $many';
}

/// ساعتان و٣٩ دقيقة، ٥٨ دقيقة، دقيقة واحدة
String formatCountdownArabic(Duration remaining) {
  if (remaining.isNegative) return '';
  final hours = remaining.inHours;
  final minutes = remaining.inMinutes % 60;
  final minuteText =
      _arabicUnit(minutes, 'دقيقة', 'دقيقتان', 'دقائق', 'دقيقة');
  if (hours > 0) {
    final hourText =
        _arabicUnit(hours, 'ساعة', 'ساعتان', 'ساعات', 'ساعة');
    if (minutes == 0) return hourText;
    return '$hourText و$minuteText';
  }
  return minuteText;
}

/// Arabic counts one, two, few and many differently, so "286 آيات" reads wrong
/// on the library list. 1 آية, 2 آيتان, 3-10 آيات, 11 and up آية.
String formatAyahCount(int count) {
  final digits = arabicDigits(count);
  if (count == 1) return 'آية واحدة';
  if (count == 2) return 'آيتان';
  if (count >= 3 && count <= 10) return '$digits آيات';
  return '$digits آية';
}
