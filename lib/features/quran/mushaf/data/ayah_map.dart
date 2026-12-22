import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Where every ayah sits on every printed page.
///
/// The plate is an image, so a tap has no idea which ayah is under it. This map
/// is the answer: for each page, the line each ayah starts and ends on, and the
/// horizontal span it occupies on each of those lines, as fractions of the page
/// width and height, so it holds at any size the page is drawn.
///
/// It is built from the layout data of this exact edition (KFGQPC Madinah V4,
/// 15 lines a page) and the page's own glyph metrics, not from guessing at
/// pixels. Pages whose word segmentation could not be matched exactly answer
/// nothing rather than answering wrong.
class AyahMap {
  AyahMap._(this._pages);

  final Map<String, Map<String, dynamic>> _pages;

  static AyahMap? _cache;

  /// Pages where the alignment is approximate: a tap there is refused.
  static const Set<int> approximatePages = {
    27, 120, 121, 122, 123, 144, 145, 177, 254, 531, 532, 533, 534,
    564, 565, 567, 568, 569, 570, 575, 576, 577, 578, 580, 581, 583,
    584, 585, 586, 588, 589, 590, 592, 593, 594, 595, 596, 597, 604,
  };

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
    if (approximatePages.contains(page)) return null;
    final entry = _pages['$page'];
    if (entry == null) return null;
    final bounds = (entry['_y'] as List).cast<num>();
    final top = bounds[0].toDouble();
    final bottom = bounds[1].toDouble();
    final lines = (entry['_n'] as num).toInt();
    if (y < top || y > bottom) return null;
    final pitch = (bottom - top) / lines;
    final line = ((y - top) / pitch).floor().clamp(0, lines - 1);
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
