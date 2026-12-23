import 'dart:convert';
import 'package:adhan/adhan.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fajr and Asr for the next [days] days; also feeds the Android widget.
Future<List<(DateTime, DateTime)>> syncAdhkarTimes({int days = 14}) async {
  final p = await SharedPreferences.getInstance();
  final hasFix = p.getDouble('lat') != null && p.getDouble('lng') != null;
  final coords =
      Coordinates(p.getDouble('lat') ?? 30.0444, p.getDouble('lng') ?? 31.2357);
  // Without a fix the times are still computed, but for Cairo. Saying which
  // city they belong to is the difference between a reminder and a wrong one.
  await p.setString('adhkar_times_city', hasFix ? '' : 'القاهرة');
  final key = p.getString('settings_calc') ?? 'egyptian';
  final params = CalculationMethod.values
      .firstWhere((m) => m.name == key,
          orElse: () => CalculationMethod.egyptian)
      .getParameters();
  params.madhab =
      p.getString('settings_asr') == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
  final prayerDays = [
    for (var d = 0; d < days; d++)
      PrayerTimes(coords,
          DateComponents.from(DateTime.now().add(Duration(days: d))), params)
  ];
  final times = prayerDays.map((t) => (t.fajr, t.asr)).toList();
  // The home-screen widget shows the next of the five, so it needs all of them,
  // not only the two the adhkar reminders hang off.
  final prayers = <Map<String, dynamic>>[];
  for (final t in prayerDays) {
    prayers.addAll([
      {'n': 'الفجر', 't': t.fajr.millisecondsSinceEpoch},
      // The prayer card prints sunrise between fajr and dhuhr, as the home
      // screen does; without it here the widget would have five entries.
      {'n': 'الشروق', 't': t.sunrise.millisecondsSinceEpoch},
      {'n': 'الظهر', 't': t.dhuhr.millisecondsSinceEpoch},
      {'n': 'العصر', 't': t.asr.millisecondsSinceEpoch},
      {'n': 'المغرب', 't': t.maghrib.millisecondsSinceEpoch},
      {'n': 'العشاء', 't': t.isha.millisecondsSinceEpoch},
    ]);
  }
  await p.setString('widget_prayers', jsonEncode(prayers));
  await refreshNativePrayerSchedule();
  await p.setString(
      'widget_times',
      times
          .expand((t) => [t.$1, t.$2])
          .map((t) => t.millisecondsSinceEpoch)
          .join(','));
  final j = jsonDecode(await rootBundle.loadString('assets/adhkar/adhkar.json'))
      as Map<String, dynamic>;
  for (final k in ['morning', 'evening']) {
    await p.setString(
        'widget_$k', jsonEncode([for (final x in j[k] as List) x[0]]));
  }
  return times;
}

Future<void> refreshNativePrayerSchedule() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await const MethodChannel('athkar/overlay')
        .invokeMethod<void>('refreshPrayerSchedule');
  } on MissingPluginException {
    // The widget and alarms belong to the native Android launcher.
  }
}
