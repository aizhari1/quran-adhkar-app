import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Where every ayah sits on every printed page.
///
/// The plate is an image, so a tap has no idea which ayah is under it. This map
/// is the answer: for each page, the line each ayah starts and ends on, and the
/// horizontal span it occupies on each of those lines, as fractions of the page
/// width and height, so it holds at any size the page is drawn.
///
/// It is built from QUL's page data for this exact edition (KFGQPC Madinah V4,
/// 15 lines a page) and the page's own glyph widths, not from guessing at
/// pixels. QUL publishes that data under CC BY 4.0, and the credit belongs with
/// it: «KFGQPC V4 layout (1441H print) — QUL, CC BY 4.0».
class AyahMap {
  AyahMap._(this._pages);

  final Map<String, Map<String, dynamic>> _pages;

  static AyahMap? _cache;

  /// Pages with no usable data: a tap there is refused rather than guessed.
  static const Set<int> refusingPages = <int>{};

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

  /// The ayah under a point, or null when the page cannot answer.
  ///
  /// [x] and [y] are fractions of the page image's width and height.
  AyahRef? hitTest(int page, double x, double y) {
    if (refusingPages.contains(page)) return null;
    final entry = _pages['$page'];
    if (entry == null) return null;
    // Each line's own band, measured from the page, rather than an even grid:
    // the first pages and the last carry fewer than fifteen lines, and a grid
    // puts a tap on the wrong one there.
    final bands = entry['_b'] as Map<String, dynamic>?;
    int? line;
    if (bands != null) {
      for (final e in bands.entries) {
        final b = (e.value as List).cast<num>();
        if (y >= b[0].toDouble() && y <= b[1].toDouble()) {
          line = int.parse(e.key);
          break;
        }
      }
      if (line == null) return null;
    } else {
      final bounds = (entry['_y'] as List).cast<num>();
      final top = bounds[0].toDouble();
      final bottom = bounds[1].toDouble();
      final lines = (entry['_n'] as num).toInt();
      if (y < top || y > bottom) return null;
      line = ((y - top) / ((bottom - top) / lines)).floor().clamp(0, lines - 1) + 1;
    }
    for (final e in entry.entries) {
      if (e.key.startsWith('_')) continue;
      final segs = e.value as List;
      final surah = (segs[0] as num).toInt();
      final ayah = (segs[1] as num).toInt();
      for (final s in segs.skip(2)) {
        final seg = s as List;
        if ((seg[0] as num).toInt() != line) continue;
        final x0 = (seg[1] as num).toDouble();
        final x1 = (seg[2] as num).toDouble();
        if (x >= x0 && x <= x1) return AyahRef(surah: surah, ayah: ayah);
      }
    }
    return null;
  }
}

class AyahRef {
  const AyahRef({required this.surah, required this.ayah});
  final int surah;
  final int ayah;

  String get key => '$surah:$ayah';
}
