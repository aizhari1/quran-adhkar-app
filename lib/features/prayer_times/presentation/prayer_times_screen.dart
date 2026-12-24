import 'package:flutter/material.dart';
import '../../../core/notifications/adhkar_times.dart';
import '../../../core/time/city_clock.dart';
import '../../city_prayers/data/city_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:adhan/adhan.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/place/place_index.dart';
import '../data/cities.dart';
import 'prayer_day_panel.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/expressive.dart';
import '../../settings/presentation/settings_screen.dart';

class PrayerTimesState {
  final Coordinates coordinates;
  final CalculationMethod method;
  final Madhab madhab;
  final DateTime date;
  final PrayerTimes? times;
  final String cityName;
  final bool isLoadingLocation;
  final String? locationError;

  /// Set when the reader picked a city by name: its own zone, so its times are
  /// read on its own clock. Null means the device's zone, which is right for a
  /// GPS fix.
  final String? timeZone;

  PrayerTimesState({
    Coordinates? coordinates,
    this.method = CalculationMethod.egyptian,
    this.madhab = Madhab.shafi,
    required this.date,
    this.times,
    this.cityName = 'القاهرة',
    this.isLoadingLocation = false,
    this.locationError,
    this.timeZone,
  }) : coordinates = coordinates ?? Coordinates(30.0444, 31.2357);

  PrayerTimesState copyWith({
    Coordinates? coordinates,
    CalculationMethod? method,
    Madhab? madhab,
    DateTime? date,
    PrayerTimes? times,
    String? cityName,
    bool? isLoadingLocation,
    String? locationError,
    bool clearError = false,
    String? timeZone,
    bool keepTimeZone = true,
  }) {
    return PrayerTimesState(
      coordinates: coordinates ?? this.coordinates,
      method: method ?? this.method,
      madhab: madhab ?? this.madhab,
      date: date ?? this.date,
      times: times ?? this.times,
      cityName: cityName ?? this.cityName,
      isLoadingLocation: isLoadingLocation ?? this.isLoadingLocation,
      locationError: clearError ? null : (locationError ?? this.locationError),
      timeZone: keepTimeZone ? (timeZone ?? this.timeZone) : timeZone,
    );
  }
}

class PrayerTimesNotifier extends StateNotifier<PrayerTimesState> {
  PrayerTimesNotifier(this._settings)
      : super(PrayerTimesState(date: DateTime.now())) {
    _applySettings();
    _calculate();
    _restore();
    _life = AppLifecycleListener(onResume: () => setDate(DateTime.now()));
  }

  late final AppLifecycleListener _life;

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    final p = await SharedPreferences.getInstance();
    final lat = p.getDouble('lat'), lng = p.getDouble('lng');
    final name = p.getString('place');
    if (lat != null && lng != null && mounted) {
      setLocation(lat, lng, name ?? 'موقعي المحفوظ');
    }
  }

  final AppSettingsState _settings;

  void _applySettings() {
    final method = _mapMethod(_settings.calculationMethod);
    final madhab =
        _settings.asrMethod == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
    state = state.copyWith(method: method, madhab: madhab);
  }

  CalculationMethod _mapMethod(String key) {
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

  void _calculate() {
    final params = state.method.getParameters();
    params.madhab = state.madhab;
    final times = PrayerTimes(
      state.coordinates,
      DateComponents.from(cityNoon(
          state.date.year, state.date.month, state.date.day, state.timeZone)),
      params,
    );
    state = state.copyWith(times: times);
  }

  void setDate(DateTime date) {
    state = state.copyWith(date: date);
    _calculate();
  }

  void setLocation(double lat, double lng, String city) {
    // A named city carries its own zone; a GPS fix keeps the device's.
    final named = cityByName(city);
    state = state.copyWith(
      coordinates: Coordinates(lat, lng),
      cityName: city,
      clearError: true,
      timeZone: named?.timeZone,
      keepTimeZone: named != null,
    );
    _calculate();
  }

  /// Asks the platform for a fix, saves it, and recalculates.
  ///
  /// Every failure path ends with an Arabic message the user can act on rather
  /// than a silent fallback to Cairo, which is what the app used to do.
  Future<void> useCurrentLocation() async {
    state = state.copyWith(isLoadingLocation: true, clearError: true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        state = state.copyWith(
          isLoadingLocation: false,
          locationError:
              'خدمة الموقع مغلقة على الجهاز. شغّلها من إعدادات الهاتف، أو اختر مدينتك من القائمة.',
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        state = state.copyWith(
          isLoadingLocation: false,
          locationError:
              'لم يُسمح بالوصول إلى الموقع. يمكنك اختيار مدينتك من القائمة.',
        );
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 25),
      );
      await _savePlace(
        position.latitude,
        position.longitude,
        await _placeLabel(position.latitude, position.longitude),
      );
    } catch (_) {
      state = state.copyWith(
        isLoadingLocation: false,
        locationError:
            'تعذّر تحديد الموقع الآن. جرّب مرة أخرى، أو اختر مدينتك من القائمة.',
      );
    }
  }

  /// The place by name, worked out on the device.
  ///
  /// The town and its governorate come from the bundled list, so naming a fix
  /// never leaves the phone and works with no signal. When the list has nothing
  /// closer than a village, the coordinates stand rather than a wrong town.
  Future<String> _placeLabel(double lat, double lng) async {
    try {
      final place = (await PlaceIndex.load()).nearest(lat, lng);
      if (place != null && place.distanceKm <= 80) return place.label;
    } catch (_) {
      // fall through to the old label
    }
    return nearestCityName(lat, lng);
  }

  /// Sets the city by hand, for anyone who would rather not share a GPS fix.
  Future<void> useCity(PrayerCity city) async {
    await _savePlace(city.latitude, city.longitude, city.name);
  }

  Future<void> _savePlace(double lat, double lng, String name) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble('lat', lat);
    await p.setDouble('lng', lng);
    await p.setString('place', name);
    if (!mounted) return;
    setLocation(lat, lng, name);
    state = state.copyWith(isLoadingLocation: false, clearError: true);
    await syncAdhkarTimes();
  }

  void syncFromSettings(AppSettingsState settings) {
    final method = _mapMethod(settings.calculationMethod);
    final madhab =
        settings.asrMethod == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
    state = state.copyWith(method: method, madhab: madhab);
    _calculate();
  }
}

final prayerTimesProvider =
    StateNotifierProvider<PrayerTimesNotifier, PrayerTimesState>((ref) {
  final settings = ref.read(appSettingsProvider);
  final notifier = PrayerTimesNotifier(settings);
  ref.listen<AppSettingsState>(appSettingsProvider, (_, next) {
    notifier.syncFromSettings(next);
  });
  return notifier;
});

class PrayerTimesScreen extends ConsumerWidget {
  const PrayerTimesScreen({super.key, this.qiblaOnly = false});
  final bool qiblaOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(prayerTimesProvider);
    final notifier = ref.read(prayerTimesProvider.notifier);
    if (qiblaOnly) {
      final bearing = Qibla(state.coordinates).direction;
      return Scaffold(
        appBar: AppBar(title: const Text('القبلة')),
        body: Center(
            child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Transform.rotate(
                angle: bearing * 3.141592653589793 / 180,
                child: Icon(Icons.navigation_outlined,
                    size: 80, color: AppColors.mutedGold)),
            const SizedBox(height: 18),
            Text(formatDegreesArabic(bearing),
                style: Theme.of(context).textTheme.headlineMedium),
            const Text('اتجاه الكعبة من الشمال مع عقارب الساعة',
                textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(state.cityName),
            const SizedBox(height: 18),
            TextButton(
                onPressed: () => _pickCity(context, notifier),
                child: const Text('اختيار مدينة')),
          ]),
        )),
      );
    }
    final times = state.times;
    if (times == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final date = state.date;
    final tomorrow = PrayerTimes(
        state.coordinates,
        DateComponents.from(DateTime(date.year, date.month, date.day + 1)),
        state.method.getParameters()..madhab = state.madhab);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('مواقيت الصلاة',
            style: TextStyle(
                fontFamily: AppTypography.classicArabic,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
        actions: [
          if (state.isLoadingLocation)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            // A bare crosshair read as a target. It is the "read my location"
            // action, so it says so.
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: TextButton.icon(
                onPressed: () => notifier.useCurrentLocation(),
                icon: const Icon(Icons.my_location, size: 17),
                label: const Text('موقعي'),
                style: TextButton.styleFrom(
                  foregroundColor: Ex.green,
                  backgroundColor: AppColors.glassFill,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  minimumSize: const Size(0, 36),
                  textStyle: const TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 34),
        children: [
          PrayerDayPanel(
              today: times,
              tomorrow: tomorrow,
              date: state.date,
              city: state.cityName,
              timeZone: state.timeZone,
              onDateChange: notifier.setDate),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppColors.cardShadow,
            ),
            child: ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              // A pin, not the mosque door: this tile says which city, and the
              // mosque mark closes into a bar below about 24dp.
              leading: const IconTile(
                  icon: AppIcon.pin, color: Ex.green, size: 40),
              title: Text(state.cityName,
                  style: const TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontWeight: FontWeight.w700)),
              subtitle: state.locationError == null
                  ? null
                  : Text(state.locationError!),
              trailing: TextButton(
                  onPressed: () => _pickCity(context, notifier),
                  child: const Text('تغيير المدينة')),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _pickCity(BuildContext context, PrayerTimesNotifier notifier) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.cardDark,
    builder: (sheetContext) => ListView.builder(
      itemCount: prayerCities.length,
      itemBuilder: (_, index) {
        final city = prayerCities[index];
        return ListTile(
          title: Text(city.name,
              style: TextStyle(color: AppColors.textOnDark)),
          onTap: () {
            Navigator.of(sheetContext).pop();
            notifier.useCity(city);
          },
        );
      },
    ),
  );
}
