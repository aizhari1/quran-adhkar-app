import 'package:adhan/adhan.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../prayer_times/data/cities.dart';
import 'live_location.dart';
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

/// The city every prayer surface reads: where he is when location is on and a
/// fix resolved, otherwise the city he saved.
///
/// One provider, so the prayer screen and the imsakiyya cannot show two
/// different cities. When the saved city is used because there is no fix, the
/// [note] says why, and the screen shows it: a city he is not in is never shown
/// silently.
class ActiveCity {
  const ActiveCity({required this.city, required this.live, this.note});

  final PrayerCity city;
  final bool live;
  final String? note;
}

final activeCityProvider = FutureProvider<ActiveCity>((ref) async {
  final saved = await ref.watch(savedCitiesProvider.future);
  final name = saved.isNotEmpty ? saved.first : 'القاهرة';
  final fallback = cityByName(name) ?? prayerCities.first;
  if (!await liveLocationEnabled()) {
    return ActiveCity(city: fallback, live: false);
  }
  try {
    final result = await locateCity();
    if (result.city != null) {
      return ActiveCity(city: result.city!, live: true);
    }
    return ActiveCity(city: fallback, live: false, note: result.reason);
  } catch (_) {
    return ActiveCity(
        city: fallback,
        live: false,
        note: 'تعذّر قراءة موقعك، فبنستخدم ${fallback.name}.');
  }
});
