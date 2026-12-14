import 'dart:math' as math;

/// One place the qibla can be computed from.
///
/// The coordinates are bundled with the app so the picker works with no
/// network: town entries are town-centre points to three decimals, which is
/// within a kilometre or so. Over Egypt's distances that moves the bearing by
/// well under a tenth of a degree, far below the compass's own error.
class QiblaPlace {
  const QiblaPlace(
    this.name,
    this.governorate,
    this.lat,
    this.lng, {
    this.capital = false,
  });

  final String name;
  final String governorate;
  final double lat;
  final double lng;

  /// True for the governorate capital, which is what the picker shows first.
  final bool capital;
}

/// Every governorate of Egypt with its capital, plus the towns people actually
/// search for. Ordered by governorate, capital first.
const List<QiblaPlace> egyptPlaces = [
  // القاهرة
  QiblaPlace('القاهرة', 'القاهرة', 30.0444, 31.2357, capital: true),
  QiblaPlace('مدينة نصر', 'القاهرة', 30.0511, 31.3656),
  QiblaPlace('مصر الجديدة', 'القاهرة', 30.091, 31.34),
  QiblaPlace('المعادي', 'القاهرة', 29.9603, 31.2569),
  QiblaPlace('حلوان', 'القاهرة', 29.85, 31.3333),
  QiblaPlace('العبور', 'القاهرة', 30.23, 31.47),
  // الجيزة
  QiblaPlace('الجيزة', 'الجيزة', 30.0131, 31.2089, capital: true),
  QiblaPlace('٦ أكتوبر', 'الجيزة', 29.9285, 30.9188),
  QiblaPlace('الشيخ زايد', 'الجيزة', 30.013, 30.97),
  QiblaPlace('البدرشين', 'الجيزة', 29.85, 31.2667),
  QiblaPlace('الصف', 'الجيزة', 29.5667, 31.2833),
  QiblaPlace('أوسيم', 'الجيزة', 30.1167, 31.1333),
  // الإسكندرية
  QiblaPlace('الإسكندرية', 'الإسكندرية', 31.2001, 29.9187, capital: true),
  QiblaPlace('برج العرب', 'الإسكندرية', 30.9167, 29.5333),
  QiblaPlace('العامرية', 'الإسكندرية', 31.0167, 29.8),
  QiblaPlace('أبو قير', 'الإسكندرية', 31.3167, 30.0667),
  QiblaPlace('المنتزه', 'الإسكندرية', 31.2833, 30.0167),
  // القليوبية
  QiblaPlace('بنها', 'القليوبية', 30.4667, 31.1833, capital: true),
  QiblaPlace('شبرا الخيمة', 'القليوبية', 30.1286, 31.2422),
  QiblaPlace('القناطر الخيرية', 'القليوبية', 30.1833, 31.1333),
  QiblaPlace('الخانكة', 'القليوبية', 30.2167, 31.3667),
  QiblaPlace('قليوب', 'القليوبية', 30.1833, 31.2167),
  // الشرقية
  QiblaPlace('الزقازيق', 'الشرقية', 30.5877, 31.502, capital: true),
  QiblaPlace('العاشر من رمضان', 'الشرقية', 30.3, 31.75),
  QiblaPlace('بلبيس', 'الشرقية', 30.4167, 31.5667),
  QiblaPlace('منيا القمح', 'الشرقية', 30.5167, 31.35),
  QiblaPlace('أبو حماد', 'الشرقية', 30.5333, 31.6833),
  QiblaPlace('فاقوس', 'الشرقية', 30.7333, 31.8),
  // الدقهلية
  QiblaPlace('المنصورة', 'الدقهلية', 31.0409, 31.3785, capital: true),
  QiblaPlace('ميت غمر', 'الدقهلية', 30.7167, 31.25),
  QiblaPlace('طلخا', 'الدقهلية', 31.05, 31.3667),
  QiblaPlace('بلقاس', 'الدقهلية', 31.2167, 31.3667),
  QiblaPlace('دكرنس', 'الدقهلية', 31.0833, 31.5833),
  QiblaPlace('المنزلة', 'الدقهلية', 31.15, 31.9333),
  // الغربية
  QiblaPlace('طنطا', 'الغربية', 30.7865, 31.0004, capital: true),
  QiblaPlace('المحلة الكبرى', 'الغربية', 30.9706, 31.1667),
  QiblaPlace('كفر الزيات', 'الغربية', 30.8167, 30.8167),
  QiblaPlace('زفتى', 'الغربية', 30.7167, 31.2333),
  QiblaPlace('السنطة', 'الغربية', 30.9333, 31.0167),
  // المنوفية
  QiblaPlace('شبين الكوم', 'المنوفية', 30.5556, 31.009, capital: true),
  QiblaPlace('منوف', 'المنوفية', 30.4667, 30.9333),
  QiblaPlace('أشمون', 'المنوفية', 30.3, 30.9833),
  QiblaPlace('قويسنا', 'المنوفية', 30.5667, 31.15),
  QiblaPlace('السادات', 'المنوفية', 30.3667, 30.5167),
  // البحيرة
  QiblaPlace('دمنهور', 'البحيرة', 31.0341, 30.4682, capital: true),
  QiblaPlace('كفر الدوار', 'البحيرة', 31.1333, 30.1333),
  QiblaPlace('رشيد', 'البحيرة', 31.4, 30.4167),
  QiblaPlace('إيتاي البارود', 'البحيرة', 30.9667, 30.5333),
  QiblaPlace('أبو المطامير', 'البحيرة', 30.9167, 30.1833),
  QiblaPlace('إدكو', 'البحيرة', 31.3, 30.3),
  // كفر الشيخ
  QiblaPlace('كفر الشيخ', 'كفر الشيخ', 31.1107, 30.9388, capital: true),
  QiblaPlace('دسوق', 'كفر الشيخ', 31.1333, 30.6333),
  QiblaPlace('فوه', 'كفر الشيخ', 31.0833, 30.7),
  QiblaPlace('بلطيم', 'كفر الشيخ', 31.5833, 31.0833),
  QiblaPlace('سيدي سالم', 'كفر الشيخ', 31.2833, 30.7833),
  // دمياط
  QiblaPlace('دمياط', 'دمياط', 31.4165, 31.8133, capital: true),
  QiblaPlace('فارسكور', 'دمياط', 31.3333, 31.75),
  QiblaPlace('كفر سعد', 'دمياط', 31.3667, 31.6833),
  QiblaPlace('رأس البر', 'دمياط', 31.5167, 31.8333),
  // بورسعيد
  QiblaPlace('بورسعيد', 'بورسعيد', 31.2653, 32.3019, capital: true),
  QiblaPlace('بورفؤاد', 'بورسعيد', 31.25, 32.3167),
  // الإسماعيلية
  QiblaPlace('الإسماعيلية', 'الإسماعيلية', 30.5965, 32.2715, capital: true),
  QiblaPlace('فايد', 'الإسماعيلية', 30.3167, 32.3),
  QiblaPlace('أبو صوير', 'الإسماعيلية', 30.4667, 32.4667),
  QiblaPlace('القنطرة شرق', 'الإسماعيلية', 30.85, 32.3333),
  // السويس
  QiblaPlace('السويس', 'السويس', 29.9668, 32.5498, capital: true),
  QiblaPlace('عتاقة', 'السويس', 29.9333, 32.4),
  QiblaPlace('الأربعين', 'السويس', 29.9833, 32.5),
  // شمال سيناء
  QiblaPlace('العريش', 'شمال سيناء', 31.1316, 33.7984, capital: true),
  QiblaPlace('الشيخ زويد', 'شمال سيناء', 31.2, 34.1),
  QiblaPlace('بئر العبد', 'شمال سيناء', 31.0333, 33.0),
  QiblaPlace('رفح', 'شمال سيناء', 31.2833, 34.25),
  // جنوب سيناء
  QiblaPlace('الطور', 'جنوب سيناء', 28.241, 33.6222, capital: true),
  QiblaPlace('شرم الشيخ', 'جنوب سيناء', 27.9158, 34.33),
  QiblaPlace('دهب', 'جنوب سيناء', 28.5, 34.5167),
  QiblaPlace('نويبع', 'جنوب سيناء', 29.0333, 34.6667),
  QiblaPlace('أبو رديس', 'جنوب سيناء', 28.9, 33.2),
  // بني سويف
  QiblaPlace('بني سويف', 'بني سويف', 29.0661, 31.0994, capital: true),
  QiblaPlace('الواسطى', 'بني سويف', 29.3333, 31.2),
  QiblaPlace('ناصر', 'بني سويف', 29.15, 31.1333),
  QiblaPlace('ببا', 'بني سويف', 28.9333, 30.9833),
  // الفيوم
  QiblaPlace('الفيوم', 'الفيوم', 29.3084, 30.8428, capital: true),
  QiblaPlace('سنورس', 'الفيوم', 29.4, 30.8667),
  QiblaPlace('إطسا', 'الفيوم', 29.2333, 30.7833),
  QiblaPlace('طامية', 'الفيوم', 29.4833, 30.95),
  // المنيا
  QiblaPlace('المنيا', 'المنيا', 28.1099, 30.7503, capital: true),
  QiblaPlace('ملوي', 'المنيا', 27.7333, 30.8333),
  QiblaPlace('بني مزار', 'المنيا', 28.5, 30.8),
  QiblaPlace('سمالوط', 'المنيا', 28.3, 30.7),
  QiblaPlace('مطاي', 'المنيا', 28.4167, 30.7833),
  // أسيوط
  QiblaPlace('أسيوط', 'أسيوط', 27.1809, 31.1837, capital: true),
  QiblaPlace('أبنوب', 'أسيوط', 27.2667, 31.15),
  QiblaPlace('منفلوط', 'أسيوط', 27.3167, 30.9667),
  QiblaPlace('ديروط', 'أسيوط', 27.55, 30.8167),
  QiblaPlace('القوصية', 'أسيوط', 27.4333, 30.8167),
  // سوهاج
  QiblaPlace('سوهاج', 'سوهاج', 26.5591, 31.6957, capital: true),
  QiblaPlace('جرجا', 'سوهاج', 26.3333, 31.8833),
  QiblaPlace('طهطا', 'سوهاج', 26.7667, 31.5),
  QiblaPlace('البلينا', 'سوهاج', 26.2333, 32.0),
  QiblaPlace('أخميم', 'سوهاج', 26.5667, 31.75),
  // قنا
  QiblaPlace('قنا', 'قنا', 26.1551, 32.716, capital: true),
  QiblaPlace('نجع حمادي', 'قنا', 26.05, 32.25),
  QiblaPlace('قفط', 'قنا', 26.0, 32.8),
  QiblaPlace('دشنا', 'قنا', 26.1167, 32.4667),
  // الأقصر
  QiblaPlace('الأقصر', 'الأقصر', 25.6872, 32.6396, capital: true),
  QiblaPlace('أرمنت', 'الأقصر', 25.6167, 32.5333),
  QiblaPlace('إسنا', 'الأقصر', 25.2833, 32.55),
  QiblaPlace('البياضية', 'الأقصر', 25.65, 32.6),
  // أسوان
  QiblaPlace('أسوان', 'أسوان', 24.0889, 32.8998, capital: true),
  QiblaPlace('كوم أمبو', 'أسوان', 24.4667, 32.95),
  QiblaPlace('إدفو', 'أسوان', 24.9833, 32.8667),
  QiblaPlace('دراو', 'أسوان', 24.4, 32.9333),
  // البحر الأحمر
  QiblaPlace('الغردقة', 'البحر الأحمر', 27.2579, 33.8116, capital: true),
  QiblaPlace('سفاجا', 'البحر الأحمر', 26.75, 33.9333),
  QiblaPlace('القصير', 'البحر الأحمر', 26.1, 34.2833),
  QiblaPlace('مرسى علم', 'البحر الأحمر', 25.0667, 34.9),
  // الوادي الجديد
  QiblaPlace('الخارجة', 'الوادي الجديد', 25.4514, 30.5464, capital: true),
  QiblaPlace('الداخلة', 'الوادي الجديد', 25.5, 28.9667),
  QiblaPlace('الفرافرة', 'الوادي الجديد', 27.05, 27.9667),
  // مطروح
  QiblaPlace('مرسى مطروح', 'مطروح', 31.3543, 27.2373, capital: true),
  QiblaPlace('الحمام', 'مطروح', 30.85, 29.4),
  QiblaPlace('سيوة', 'مطروح', 29.2, 25.5167),
  QiblaPlace('السلوم', 'مطروح', 31.55, 25.15),
];

/// Search over the bundled list: matches the town or its governorate, ignoring
/// the hamza and ta-marbuta spellings people type.
List<QiblaPlace> searchPlaces(String query) {
  final q = _normalise(query.trim());
  if (q.isEmpty) return egyptPlaces;
  final hits = <QiblaPlace>[];
  for (final place in egyptPlaces) {
    if (_normalise(place.name).contains(q) ||
        _normalise(place.governorate).contains(q)) {
      hits.add(place);
    }
  }
  return hits;
}

String _normalise(String s) => s
    .replaceAll('أ', 'ا')
    .replaceAll('إ', 'ا')
    .replaceAll('آ', 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll('٦', '6');

/// The nearest bundled place to a device fix, so an automatic location can be
/// named instead of shown as bare numbers. Null when nothing is close.
QiblaPlace? nearestPlace(double lat, double lng, {double maxKm = 60}) {
  QiblaPlace? best;
  var bestKm = maxKm;
  for (final place in egyptPlaces) {
    final km = _km(lat, lng, place.lat, place.lng);
    if (km < bestKm) {
      bestKm = km;
      best = place;
    }
  }
  return best;
}

double _km(double lat1, double lng1, double lat2, double lng2) {
  const earth = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return earth * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

