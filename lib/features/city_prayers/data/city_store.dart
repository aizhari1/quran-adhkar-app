import 'package:adhan/adhan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../prayer_times/data/cities.dart';
import 'month_table.dart';

const _citiesKey = 'city_prayers_cities';

/// The cities the reader keeps an eye on. Cairo is there from the first launch
/// so the section is never empty, and the list lives in preferences so it
/// survives a restart.
class SavedCitiesNotifier extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_citiesKey);
    final saved = raw == null
        ? <String>[]
        : raw.split('|').where((c) => c.trim().isNotEmpty).toList();
    return saved.isEmpty ? const ['القاهرة'] : saved;
  }

  Future<void> _save(List<String> cities) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_citiesKey, cities.join('|'));
    state = AsyncData(cities);
  }

  Future<void> add(String city) async {
    final current = state.valueOrNull ?? const <String>[];
    if (current.contains(city)) return;
    await _save([...current, city]);
  }

  Future<void> remove(String city) async {
    final current = state.valueOrNull ?? const <String>[];
    if (current.length <= 1) return;
    await _save(current.where((c) => c != city).toList());
  }
}

final savedCitiesProvider =
    AsyncNotifierProvider<SavedCitiesNotifier, List<String>>(
        SavedCitiesNotifier.new);

PrayerCity? cityByName(String name) {
  for (final city in prayerCities) {
    if (city.name == name) return city;
  }
  return null;
}

/// The calculation and madhab from Settings, read straight from the keys the
/// settings screen persists. The monthly table therefore uses the same values
/// the day's own card uses, without depending on the settings notifier.
class CalcSettings {
  const CalcSettings({required this.method, required this.madhab});

  final CalculationMethod method;
  final Madhab madhab;
}

final calcSettingsProvider = FutureProvider<CalcSettings>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return CalcSettings(
    method: methodFor(prefs.getString('settings_calc') ?? 'egyptian'),
    madhab: (prefs.getString('settings_asr') ?? 'shafi') == 'hanafi'
        ? Madhab.hanafi
        : Madhab.shafi,
  );
});
