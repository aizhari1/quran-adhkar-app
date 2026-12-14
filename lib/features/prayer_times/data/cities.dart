import 'dart:math' as math;

import 'dart:math' as math;

/// A short offline list of cities with coordinates.
///
/// The app used to hardcode Cairo, so anyone outside it got prayer times for a
/// city they are not in. GPS fixes that when the user allows it, and this list
/// covers the case where they do not: it names the fix and lets them pick a city
/// by hand without a network call or a second dependency.
class PrayerCity {
  final String name;
  final double latitude;
  final double longitude;
  const PrayerCity(this.name, this.latitude, this.longitude);
}

const List<PrayerCity> prayerCities = [
  PrayerCity('القاهرة', 30.0444, 31.2357),
  PrayerCity('الجيزة', 30.0131, 31.2089),
  PrayerCity('الإسكندرية', 31.2001, 29.9187),
  PrayerCity('المنصورة', 31.0409, 31.3785),
  PrayerCity('طنطا', 30.7865, 31.0004),
  PrayerCity('بورسعيد', 31.2653, 32.3019),
  PrayerCity('السويس', 29.9668, 32.5498),
  PrayerCity('الإسماعيلية', 30.6043, 32.2715),
  PrayerCity('الفيوم', 29.3084, 30.8428),
  PrayerCity('المنيا', 28.1099, 30.7503),
  PrayerCity('أسيوط', 27.1809, 31.1837),
  PrayerCity('سوهاج', 26.5591, 31.6957),
  PrayerCity('قنا', 26.1551, 32.7160),
  PrayerCity('الأقصر', 25.6872, 32.6396),
  PrayerCity('أسوان', 24.0889, 32.8998),
  PrayerCity('الغردقة', 27.2579, 33.8116),
  PrayerCity('شرم الشيخ', 27.9158, 34.3300),
  PrayerCity('مرسى مطروح', 31.3543, 27.2373),
  PrayerCity('مكة المكرمة', 21.3891, 39.8579),
  PrayerCity('المدينة المنورة', 24.5247, 39.5692),
  PrayerCity('جدة', 21.4858, 39.1925),
  PrayerCity('الرياض', 24.7136, 46.6753),
  PrayerCity('الدوحة', 25.2854, 51.5310),
  PrayerCity('الكويت', 29.3759, 47.9774),
  PrayerCity('المنامة', 26.2285, 50.5860),
  PrayerCity('مسقط', 23.5880, 58.3829),
  PrayerCity('دبي', 25.2048, 55.2708),
  PrayerCity('أبو ظبي', 24.4539, 54.3773),
  PrayerCity('عمّان', 31.9454, 35.9284),
  PrayerCity('القدس', 31.7683, 35.2137),
  PrayerCity('غزة', 31.5017, 34.4668),
  PrayerCity('بيروت', 33.8938, 35.5018),
  PrayerCity('دمشق', 33.5138, 36.2765),
  PrayerCity('بغداد', 33.3152, 44.3661),
  PrayerCity('الخرطوم', 15.5007, 32.5599),
  PrayerCity('طرابلس', 32.8872, 13.1913),
  PrayerCity('تونس', 36.8065, 10.1815),
  PrayerCity('الجزائر', 36.7538, 3.0588),
  PrayerCity('الرباط', 34.0209, -6.8416),
  PrayerCity('إستانبول', 41.0082, 28.9784),
  PrayerCity('لندن', 51.5074, -0.1278),
  PrayerCity('باريس', 48.8566, 2.3522),
  PrayerCity('برلين', 52.5200, 13.4050),
  PrayerCity('نيويورك', 40.7128, -74.0060),
  PrayerCity('تورونتو', 43.6532, -79.3832),
  PrayerCity('كوالالمبور', 3.1390, 101.6869),
  PrayerCity('جاكرتا', -6.2088, 106.8456),
];

/// Names the nearest city in the list when the fix is close enough to be
/// recognisable, and otherwise reports the coordinates themselves so the header
/// never claims a city the user is not in.
String nearestCityName(double latitude, double longitude) {
  PrayerCity? best;
  var bestDistance = double.infinity;
  for (final city in prayerCities) {
    final distance = _roughDistanceKm(latitude, longitude, city.latitude, city.longitude);
    if (distance < bestDistance) {
      bestDistance = distance;
      best = city;
    }
  }
  if (best != null && bestDistance <= 60) return best.name;
  final lat = latitude.abs().toStringAsFixed(2);
  final lng = longitude.abs().toStringAsFixed(2);
  return 'موقعي الحالي ($lat، $lng)';
}

/// Equirectangular approximation, accurate enough for a nearest-city lookup.
double _roughDistanceKm(double lat1, double lng1, double lat2, double lng2) {
  const kmPerDegree = 111.32;
  final midLat = (lat1 + lat2) / 2 * math.pi / 180;
  final dx = (lng1 - lng2) * kmPerDegree * math.cos(midLat);
  final dy = (lat1 - lat2) * kmPerDegree;
  return math.sqrt(dx * dx + dy * dy);
}
