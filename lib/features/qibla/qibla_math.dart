import 'dart:math' as math;

/// The maths behind the qibla screen, kept apart from the widgets so it can be
/// checked on its own.
class QiblaMath {
  QiblaMath._();

  /// The Kaaba.
  static const double kaabaLat = 21.4224779;
  static const double kaabaLng = 39.8251832;

  static double _rad(double degrees) => degrees * math.pi / 180;

  /// The initial great-circle bearing from [lat]/[lng] to the Kaaba, in degrees
  /// clockwise from true north.
  static double bearing(double lat, double lng) {
    final phi1 = _rad(lat);
    final phi2 = _rad(kaabaLat);
    final dLng = _rad(kaabaLng - lng);
    final y = math.sin(dLng) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLng);
    final degrees = math.atan2(y, x) * 180 / math.pi;
    return (degrees + 360) % 360;
  }

  /// Great-circle distance in kilometres, for the line under the dial.
  static double distanceKm(double lat, double lng) {
    const earth = 6371.0;
    final dLat = _rad(kaabaLat - lat);
    final dLng = _rad(kaabaLng - lng);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat)) *
            math.cos(_rad(kaabaLat)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return earth * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  /// Signed smallest turn from [from] to [to], in -180..180 degrees.
  static double shortestTurn(double from, double to) {
    var diff = (to - from) % 360;
    if (diff > 180) diff -= 360;
    if (diff < -180) diff += 360;
    return diff;
  }
}
