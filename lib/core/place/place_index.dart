import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;

import '../../features/qibla/data/places_eg.dart';

/// A place the app can name on its own, with no network call and without
/// sending the fix anywhere.
class PlaceName {
  const PlaceName({
    required this.name,
    required this.region,
    required this.country,
    required this.distanceKm,
  });

  /// The place itself, in Arabic where the data carries an Arabic name.
  final String name;

  /// The governorate for Egypt, the first-level region elsewhere. Empty when
  /// the data has nothing better than the country.
  final String region;

  /// The country, in Arabic where we have a name for it.
  final String country;

  /// How far the fix is from the place's own point, in kilometres.
  final double distanceKm;

  String get label => region.isEmpty ? name : '$name، $region';

  String get full => country.isEmpty ? label : '$label، $country';
}

class _City {
  const _City(this.name, this.nameAr, this.lat, this.lng, this.cc, this.admin1,
      this.population, this.capital);

  final String name;
  final String nameAr;
  final double lat;
  final double lng;
  final String cc;
  final String admin1;
  final int population;
  final bool capital;
}

/// The bundled gazetteer: Egypt's towns and governorates from the app's own
/// list, plus world capitals and cities over 50k from GeoNames.
///
/// Everything here is local. Naming a fix never leaves the device, which is the
/// point: a prayer-time app that ships coordinates to a geocoder is telling a
/// third party where its user prays.
class PlaceIndex {
  PlaceIndex._(this._cities, this._countries);

  final List<_City> _cities;
  final Map<String, String> _countries;

  static PlaceIndex? _cache;

  /// Loads the bundled list once and keeps it.
  static Future<PlaceIndex> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/places/world_cities.json');
    final data = json.decode(raw) as Map<String, dynamic>;
    final countries = (data['countries'] as Map<String, dynamic>)
        .map((k, v) => MapEntry(k, v as String));
    final cities = <_City>[];
    for (final row in (data['cities'] as List<dynamic>)) {
      final r = row as List<dynamic>;
      cities.add(_City(
        r[0] as String,
        (r[1] as String?) ?? '',
        (r[2] as num).toDouble(),
        (r[3] as num).toDouble(),
        r[4] as String,
        (r[5] as String?) ?? '',
        (r[6] as num).toInt(),
        (r[7] as String?) == 'PPLC',
      ));
    }
    final index = PlaceIndex._(cities, countries);
    _cache = index;
    return index;
  }

  /// The place a fix belongs to, or null when the list has nothing usable.
  ///
  /// Egypt is answered from the app's own town list first: it carries the
  /// governorate in Arabic for every town in it, which the world list does not.
  PlaceName? nearest(double lat, double lng) {
    _City? best;
    var bestKm = double.infinity;
    for (final c in _cities) {
      final km = distanceKm(lat, lng, c.lat, c.lng);
      if (km < bestKm) {
        bestKm = km;
        best = c;
      }
    }

    QiblaPlace? egBest;
    var egKm = double.infinity;
    for (final p in egyptPlaces) {
      final km = distanceKm(lat, lng, p.lat, p.lng);
      if (km < egKm) {
        egKm = km;
        egBest = p;
      }
    }

    // Inside Egypt the app's own list wins: it is a town list with governorates,
    // and its Arabic is the name people actually use. Outside it, the world list
    // is the only thing that has an answer.
    final egWins = egBest != null && (egKm <= 60 || egKm <= bestKm * 1.5);
    if (egWins) {
      return PlaceName(
        name: egBest.name,
        region: egBest.governorate,
        country: _countries['EG'] ?? 'مصر',
        distanceKm: egKm,
      );
    }
    if (best == null) return null;
    final arabic = best.nameAr.isNotEmpty ? best.nameAr : best.name;
    return PlaceName(
      name: arabic,
      region: '',
      country: _countries[best.cc] ?? best.cc,
      distanceKm: bestKm,
    );
  }

  /// Great-circle distance in kilometres.
  static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0088;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * r * math.asin(math.min(1, math.sqrt(a)));
  }
}
