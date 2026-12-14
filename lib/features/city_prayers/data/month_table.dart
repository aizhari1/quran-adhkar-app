import 'package:adhan/adhan.dart';

import '../../../core/time/city_clock.dart';
import '../../prayer_times/data/cities.dart';

/// One day of a month, from the same calculation the app already uses for the
/// day's own card: same coordinates, same method, same madhab. The table and
/// the card can never disagree, because there is only one calculation.
class DayTimes {
  const DayTimes({
    required this.date,
    required this.fajr,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  final DateTime date;
  final DateTime fajr;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;
}

int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

List<DayTimes> monthRows({
  required PrayerCity city,
  required CalculationMethod method,
  required Madhab madhab,
  required int year,
  required int month,
}) {
  final params = method.getParameters();
  params.madhab = madhab;
  final coordinates = Coordinates(city.latitude, city.longitude);
  final count = daysInMonth(year, month);
  return [
    for (var day = 1; day <= count; day++)
      () {
        final times = PrayerTimes(
          coordinates,
          DateComponents.from(cityNoon(year, month, day, city.timeZone)),
          params,
        );
        // The calculation gives instants; the table shows the city's clock.
        DateTime onCityClock(DateTime t) => wallClock(t, city.timeZone);
        return DayTimes(
          date: DateTime(year, month, day),
          fajr: onCityClock(times.fajr),
          dhuhr: onCityClock(times.dhuhr),
          asr: onCityClock(times.asr),
          maghrib: onCityClock(times.maghrib),
          isha: onCityClock(times.isha),
        );
      }(),
  ];
}

/// The calculation the reader picked in Settings, read from the same stored
/// keys the settings screen writes, so the table and the day's card are driven
/// by one value. Defaults match the app's own defaults.
CalculationMethod methodFor(String key) {
  switch (key) {
    case 'muslim_world_league':
      return CalculationMethod.muslim_world_league;
    case 'karachi':
      return CalculationMethod.karachi;
    case 'umm_al_qura':
      return CalculationMethod.umm_al_qura;
    case 'north_america':
      return CalculationMethod.north_america;
    default:
      return CalculationMethod.egyptian;
  }
}
