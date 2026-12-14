import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Reading a calculated time on the city's own clock.
///
/// The prayer calculation returns a real instant, correct wherever it is read.
/// What changes between cities is the clock it is read on: Medina's Dhuhr read
/// on a Cairo phone lands an hour early. Everything the app shows for a city
/// goes through here first, so the table and the day's card say the same thing
/// and a DST change is handled by the zone database rather than by arithmetic.
bool _ready = false;

void ensureTimeZonesLoaded() {
  if (_ready) return;
  tz_data.initializeTimeZones();
  _ready = true;
}

tz.Location? _location(String? timeZone) {
  if (timeZone == null || timeZone.isEmpty) return null;
  ensureTimeZonesLoaded();
  try {
    return tz.getLocation(timeZone);
  } catch (_) {
    return null;
  }
}

/// The instant as the city's wall clock. Falls back to the instant itself when
/// the zone is unknown, so a bad name shows device time rather than nothing.
DateTime wallClock(DateTime instant, String? timeZone) {
  final location = _location(timeZone);
  if (location == null) return instant;
  return tz.TZDateTime.from(instant, location);
}

/// A calendar day at noon in the city's own zone. The calculation is asked for
/// that city's day, not the phone's, so a city a day ahead still gets its own
/// date.
DateTime cityNoon(int year, int month, int day, String? timeZone) {
  final location = _location(timeZone);
  if (location == null) return DateTime(year, month, day, 12);
  return tz.TZDateTime(location, year, month, day, 12);
}
