import 'dart:convert';
import 'dart:ui' show Rect;

import 'package:flutter/services.dart' show rootBundle;

/// How much of each plate is page and how much is the printed margin.
///
/// Every plate carries the paper's own margin. On a mid-surah page the ink runs
/// from row 282 to row 1883 of 2160 — 13.1% of white above the first line and
/// 12.9% below the last — and on a phone that reads as a page floating in white.
/// The margin is not the app's: the plate is drawn at the right shape (the ink's
/// own aspect matches the plate's to three decimals), it is simply paper.
///
/// So each plate was measured, pixel by pixel, and this holds the rectangle of
/// what is actually printed on it, in fractions of the plate, with a few pixels
/// of air. Fitting that rectangle instead of the whole plate makes the page
/// bigger without ever cropping into a line of Quran or an ornament: the
/// rectangle always contains everything the plate has on it.
///
/// 432 of the 604 pages share one rectangle — the standard fifteen-line grid.
/// The rest are the short-surah pages whose header bands and ornaments run
/// closer to the paper's edge; they get their own, which is why their type can
/// differ from the grid pages by up to 3.4%.
class PlateCrops {
  PlateCrops._(this._rects);

  final Map<String, Rect> _rects;

  static PlateCrops? _cache;

  /// The rectangle the standard pages share, used until the table has loaded
  /// and for any page the table does not name.
  static const Rect grid = Rect.fromLTRB(0.0370, 0.1128, 0.9710, 0.8817);

  static Future<PlateCrops> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/mushaf/plate_crop.json');
    final data = json.decode(raw) as Map<String, dynamic>;
    final rects = <String, Rect>{};
    data.forEach((page, value) {
      final box = (value as List).cast<num>();
      rects[page] = Rect.fromLTRB(
          box[0].toDouble(), box[1].toDouble(), box[2].toDouble(), box[3].toDouble());
    });
    final crops = PlateCrops._(rects);
    _cache = crops;
    return crops;
  }

  Rect of(int page) => _rects['$page'] ?? grid;
}
