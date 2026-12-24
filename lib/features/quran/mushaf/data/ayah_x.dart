import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'ayah_map.dart';

/// Where an ayah sits across the width of a printed line.
///
/// The plate is an image, so the map in [AyahMap] knows which ayahs a line
/// carries but not where one ends and the next begins. This file is that
/// missing measurement, taken from the printed page itself: the ink of each
/// line is split into its printed words, and each ayah's end marker — the
/// rosette the print puts after its last word — is found by its shape, so the
/// line can be cut at the marker instead of guessed at.
///
/// Two things come out of it:
///
/// * [refAt] answers a tap on a line that carries more than one ayah with the
///   one ayah under the finger, so the reader no longer has to pick from a
///   list of the line's ayahs.
/// * [rangeOf] gives the same span back for the recitation highlight, so the
///   band drawn while a page is playing covers the ayah being recited and not
///   the ayah printed beside it.
///
/// A line the measurement could not resolve is simply absent: the reader then
/// gets the short choice of the line's ayahs, which is what happened before,
/// rather than a boundary the app made up.
class AyahX {
  AyahX._(this._pages);

  final Map<String, dynamic> _pages;

  static AyahX? _cache;

  static Future<AyahX> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/mushaf/ayah_x.json');
    final map = AyahX._(json.decode(raw) as Map<String, dynamic>);
    _cache = map;
    return map;
  }

  /// The horizontal span of a line's ink, as fractions of the page width.
  List<double>? extentOf(int page, int line) {
    final ext = (_pages['$page'] as Map<String, dynamic>?)?['e'];
    if (ext is! Map) return null;
    final raw = ext['$line'];
    if (raw is! List || raw.length != 2) return null;
    return [(raw[0] as num).toDouble(), (raw[1] as num).toDouble()];
  }

  /// The measured span of one ayah on one line, or null when the line was not
  /// resolved. Fractions of the page width, from the left edge.
  List<double>? rangeOf(int page, int line, AyahRef ref) {
    final splits = (_pages['$page'] as Map<String, dynamic>?)?['s'];
    if (splits is! Map) return null;
    final per = splits['$line'];
    if (per is! Map) return null;
    final raw = per[ref.key];
    if (raw is! List || raw.length != 2) return null;
    return [(raw[0] as num).toDouble(), (raw[1] as num).toDouble()];
  }

  /// The ayah under a horizontal position on a line that carries several.
  ///
  /// Returns null when the line was not measured, which is the signal to ask
  /// the reader which ayah was meant rather than answer with a guess.
  AyahRef? refAt(int page, int line, double x) {
    final splits = (_pages['$page'] as Map<String, dynamic>?)?['s'];
    if (splits is! Map) return null;
    final per = splits['$line'];
    if (per is! Map) return null;
    for (final entry in per.entries) {
      final raw = entry.value;
      if (raw is! List || raw.length != 2) continue;
      final x0 = (raw[0] as num).toDouble();
      final x1 = (raw[1] as num).toDouble();
      if (x >= x0 - 0.004 && x <= x1 + 0.004) {
        final parts = (entry.key as String).split(':');
        if (parts.length != 2) continue;
        final surah = int.tryParse(parts[0]);
        final ayah = int.tryParse(parts[1]);
        if (surah == null || ayah == null) continue;
        return AyahRef(surah: surah, ayah: ayah);
      }
    }
    return null;
  }
}

/// One printed band an ayah occupies, ready to be drawn: the line's vertical
/// span from the page map, and the horizontal span from the measurement (or
/// the whole line's ink when the line carries this ayah alone).
class AyahBand {
  const AyahBand(this.line, this.y0, this.y1, this.x0, this.x1);

  final int line;
  final double y0;
  final double y1;
  final double x0;
  final double x1;
}
