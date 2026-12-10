import 'dart:convert';
import 'package:adhan/adhan.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fajr and Asr for the next [days] days; also feeds the Android widget.
Future<List<(DateTime, DateTime)>> syncAdhkarTimes({int days = 14}) async {
  final p = await SharedPreferences.getInstance();
  final coords = Coordinates(
      p.getDouble('lat') ?? 30.0444, p.getDouble('lng') ?? 31.2357);
  final key = p.getString('settings_calc') ?? 'egyptian';
  final params = CalculationMethod.values
      .firstWhere((m) => m.name == key,
          orElse: () => CalculationMethod.egyptian)
      .getParameters();
  params.madhab =
      p.getString('settings_asr') == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
  final times = [
    for (var d = 0; d < days; d++)
      PrayerTimes(coords,
          DateComponents.from(DateTime.now().add(Duration(days: d))), params)
  ].map((t) => (t.fajr, t.asr)).toList();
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
