/// Where the reader actually is, when he lets the app look.
///
/// The app's times are calculated for a city, so a fix is resolved to the
/// nearest city in the app's own list rather than to raw coordinates: the
/// calculation, the month table and the imsakiyya then all agree, and the
/// screen can say which city it is using. A fix that is nowhere near a known
/// city resolves to nothing, and the saved city stays — the app never shows a
/// city it did not actually resolve.
library;

import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../prayer_times/data/cities.dart';

/// How far a fix may be from a city and still be called that city.
const double _maxKm = 120;

const String liveLocationKey = 'live_location';

double _kmBetween(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  final dLat = (lat2 - lat1) * math.pi / 180;
  final dLon = (lon2 - lon1) * math.pi / 180;
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * math.pi / 180) *
          math.cos(lat2 * math.pi / 180) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return 2 * r * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

/// The nearest city in the app's list, or null when the fix is too far from
/// any of them to be honest about.
PrayerCity? nearestCity(double latitude, double longitude) {
  PrayerCity? best;
  var bestKm = double.infinity;
  for (final city in prayerCities) {
    final km = _kmBetween(latitude, longitude, city.latitude, city.longitude);
    if (km < bestKm) {
      bestKm = km;
      best = city;
    }
  }
  if (best == null || bestKm > _maxKm) return null;
  return best;
}

class LiveLocationResult {
  const LiveLocationResult({this.city, required this.reason});

  /// The city the fix resolved to, when it did.
  final PrayerCity? city;

  /// Why there is no city, in words the screen can show: permission refused,
  /// location off, or no known city near him.
  final String? reason;
}

/// Asks for permission if needed, reads one fix, and resolves it to a city.
Future<LiveLocationResult> locateCity() async {
  final serviceOn = await Geolocator.isLocationServiceEnabled();
  if (!serviceOn) {
    return const LiveLocationResult(
        reason: 'خدمة الموقع مقفولة في الموبايل، فمش قادرين نعرف مكانك.');
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    return const LiveLocationResult(
        reason: 'مفيش إذن موقع، فمش قادرين نعرف مكانك.');
  }
  if (permission == LocationPermission.deniedForever) {
    return const LiveLocationResult(
        reason: 'إذن الموقع مرفوض دايمًا. افتحه من إعدادات التطبيق.');
  }
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.low),
  ).timeout(const Duration(seconds: 12));
  final city = nearestCity(position.latitude, position.longitude);
  if (city == null) {
    return const LiveLocationResult(
        reason: 'إنت بعيد عن أقرب مدينة في القايمة، فبنستخدم المدينة المحفوظة.');
  }
  return LiveLocationResult(city: city);
}

Future<bool> liveLocationEnabled() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(liveLocationKey) ?? false;
}

Future<void> setLiveLocation(bool on) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(liveLocationKey, on);
}
