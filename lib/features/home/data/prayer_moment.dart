import '../../../core/format/arabic_numbers.dart';
import '../../city_prayers/data/month_table.dart';

/// What the home head may say about prayer, and when it may say it.
///
/// A countdown of eight hours and "its time has come" cannot both be true. So
/// the head has two states, split at the exact instant a prayer's time arrives:
///
///  * ahead — the next prayer has not come yet, so the head names it with the
///    time left: «الفجر بعد ٧ ساعات و٥٩ دقيقة»;
///  * due — a prayer's window is open, so the head says so and carries the
///    following prayer's countdown: «حان وقت الفجر» / «الظهر بعد ٦ ساعات».
///
/// The flip is the prayer's own time, not a rounded minute or a guess.
class PrayerMoment {
  const PrayerMoment({
    required this.due,
    required this.name,
    required this.time,
    required this.detail,
  });

  /// True once [name]'s time has arrived and before the next prayer's.
  final bool due;

  /// The prayer the head is about: the current one when [due], else the next.
  final String name;

  /// Its clock time, formatted for reading.
  final String time;

  /// The line under the title: the next prayer's countdown when [due], the
  /// clock time when ahead.
  final String detail;

  String get title => due ? 'حان وقت $name' : '$name بعد $detail';
}

/// The day's five prayers in order, as the app calculates them.
List<(String, DateTime)> dayPrayers(DayTimes row) => [
      ('الفجر', row.fajr),
      ('الظهر', row.dhuhr),
      ('العصر', row.asr),
      ('المغرب', row.maghrib),
      ('العشاء', row.isha),
    ];

/// The head's state at [now], which must be on the city clock.
PrayerMoment prayerMoment(DayTimes row, DateTime now) {
  final prayers = dayPrayers(row);

  // Before fajr the next prayer is fajr itself; nothing of today has come yet.
  if (now.isBefore(prayers.first.$2)) {
    final countdown = prayers.first.$2.difference(now);
    return PrayerMoment(
      due: false,
      name: prayers.first.$1,
      time: formatTimeArabic(prayers.first.$2),
      detail: formatCountdownArabic(countdown),
    );
  }

  var current = prayers.first;
  for (final p in prayers) {
    if (!now.isBefore(p.$2)) current = p;
  }
  final after = prayers.where((p) => p.$2.isAfter(now));
  final next = after.isEmpty
      // After isha the next prayer is tomorrow's fajr.
      ? ('الفجر', prayers.first.$2.add(const Duration(days: 1)))
      : after.first;

  return PrayerMoment(
    due: true,
    name: current.$1,
    time: formatTimeArabic(current.$2),
    detail: '${next.$1} بعد ${formatCountdownArabic(next.$2.difference(now))}',
  );
}
