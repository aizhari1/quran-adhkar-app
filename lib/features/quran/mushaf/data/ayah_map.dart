import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Which ayahs a tap on the printed page can mean.
///
/// The plate is an image, so a tap has no idea which ayah is under it. What the
/// page does give, measured from the page itself, is the band of each of its
/// printed lines. A line that carries one ayah answers with it. A line that
/// carries several does not guess which of them was meant: it offers them, and
/// the reader picks. A wrong ayah is worse than a short choice.
///
/// The word data behind it is QUL's page data for this exact edition (KFGQPC
/// Madinah V4, 1441H print, 15 lines a page), published under CC BY 4.0, and
/// the credit belongs with it: «KFGQPC V4 layout (1441H print) — QUL, CC BY 4.0».
class AyahMap {
  AyahMap._(this._pages);

  final Map<String, Map<String, dynamic>> _pages;

  static AyahMap? _cache;

  static Future<AyahMap> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/mushaf/ayah_map.json');
    final data = json.decode(raw) as Map<String, dynamic>;
    final pages = <String, Map<String, dynamic>>{};
    data.forEach((k, v) => pages[k] = (v as Map).cast<String, dynamic>());
    final map = AyahMap._(pages);
    _cache = map;
    return map;
  }

  /// The line under a point, and what that line can mean.
  ///
  /// [x] and [y] are fractions of the page image's width and height. [x] is
  /// accepted but decides nothing: the horizontal boundary between two ayahs
  /// sharing a line is not measured, so no answer is built on it.
  AyahHit? hitTest(int page, double x, double y) {
    final entry = _pages['$page'];
    if (entry == null) return null;
    final bands = entry['_b'] as Map<String, dynamic>?;
    final lines = entry['_l'] as Map<String, dynamic>?;
    if (bands == null || lines == null) return null;
    String? key;
    for (final e in bands.entries) {
      final b = (e.value as List).cast<num>();
      if (y >= b[0].toDouble() && y <= b[1].toDouble()) {
        key = e.key;
        break;
      }
    }
    if (key == null) return null;
    final raw = lines[key] as List?;
    if (raw == null || raw.isEmpty) return null;
    final ayahs = raw
        .map((e) => (e as List).cast<num>())
        .map((p) => AyahRef(surah: p[0].toInt(), ayah: p[1].toInt()))
        .toList(growable: false);
    if (ayahs.length == 1) {
      return AyahHit(line: int.parse(key), ref: ayahs.first, candidates: ayahs);
    }
    return AyahHit(line: int.parse(key), candidates: ayahs);
  }

  /// The vertical span of one printed line, as fractions of the page height.
  List<double>? bandOf(int page, int line) {
    final entry = _pages['$page'];
    final bands = entry?['_b'] as Map<String, dynamic>?;
    final raw = bands?['$line'];
    if (raw is! List || raw.length != 2) return null;
    return [(raw[0] as num).toDouble(), (raw[1] as num).toDouble()];
  }

  /// The lines an ayah is printed on, in page order. Empty when the page does
  /// not carry that ayah at all.
  List<int> linesOf(int page, AyahRef ref) {
    final entry = _pages['$page'];
    final lines = entry?['_l'] as Map<String, dynamic>?;
    if (lines == null) return const [];
    final out = <int>[];
    for (final e in lines.entries) {
      final raw = e.value;
      if (raw is! List) continue;
      final carries = raw.any((p) {
        if (p is! List || p.length < 2) return false;
        return (p[0] as num).toInt() == ref.surah &&
            (p[1] as num).toInt() == ref.ayah;
      });
      if (!carries) continue;
      final line = int.tryParse(e.key);
      if (line != null) out.add(line);
    }
    out.sort();
    return out;
  }
}

/// What a tap on a line means: one ayah when the line carries one, otherwise a
/// short choice among the ayahs that share the line.
class AyahHit {
  const AyahHit({required this.line, required this.candidates, this.ref});

  final int line;
  final List<AyahRef> candidates;
  final AyahRef? ref;

  bool get isChoice => ref == null;
}

class AyahRef {
  const AyahRef({required this.surah, required this.ayah});

  final int surah;
  final int ayah;

  String get key => '$surah:$ayah';

  @override
  bool operator ==(Object other) =>
      other is AyahRef && other.surah == surah && other.ayah == ayah;

  @override
  int get hashCode => Object.hash(surah, ayah);
}
