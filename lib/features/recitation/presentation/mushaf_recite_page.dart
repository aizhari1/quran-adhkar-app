/// Recitation on the printed page.
///
/// The plate is our own 604-page mushaf image, and it is shown whole: every
/// ayah of the page is there, printed, the way the page is printed. What
/// changes in recitation mode is a translucent yellow band over the lines of
/// the ayah being recited — the page is never covered and never blanked, so a
/// reader can see the whole passage he is in, before and after the line he is
/// on. Nothing is redrawn: the band is a wash over the same pixels.
library;

import 'package:flutter/material.dart';

import '../../quran/mushaf/data/ayah_map.dart';

class MushafRecitePage extends StatelessWidget {
  const MushafRecitePage({
    super.key,
    required this.page,
    required this.surah,
    required this.ayahs,
    required this.revealed,
    required this.started,
    required this.onStart,
    this.firstAyah = 1,
    this.listening = false,
    this.current,
  });

  /// The printed pages are all 1080 × 2160.
  static const double plateAspect = 0.5;

  final int page;
  final int surah;
  final List<String> ayahs;

  /// Which ayahs the model has confirmed, by index in [ayahs].
  final Set<int> revealed;
  final bool started;
  final bool listening;
  final VoidCallback onStart;
  final int firstAyah;

  /// The ayah he is reciting now. Its printed lines are shown even before the
  /// model confirms anything: a reader looking at a blank leaf while he
  /// recites has lost the page he came to read, and the page is the point.
  final int? current;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AyahMap>(
      future: AyahMap.load(),
      builder: (context, snapshot) {
        final map = snapshot.data;
        return LayoutBuilder(builder: (context, box) {
          final width = box.maxWidth;
          final height = box.maxHeight;
          var w = width;
          var h = w / plateAspect;
          if (h > height) {
            h = height;
            w = h * plateAspect;
          }
          final bands = map == null ? const <Rect>[] : _bands(map);
          return Center(
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/mushaf/p$page.webp',
                      fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                  // The ayah he is on, washed in the colour the app uses for a
                  // mark, so the eye lands on the line he is reciting without
                  // anything being taken off the page.
                  if (started && bands.isNotEmpty)
                    for (final band in bands)
                      Positioned(
                        left: w * band.left,
                        top: h * band.top,
                        width: w * (band.right - band.left),
                        height: h * (band.bottom - band.top),
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0x40F2C14E),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                  if (!started)
                    Center(
                      child: FilledButton(
                        onPressed: onStart,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF415A36),
                          foregroundColor: const Color(0xFFFBF9F1),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 26, vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24)),
                        ),
                        child: Text('ابدأ التلاوة',
                            style: TextStyle(
                                fontFamily: 'IBMPlexSansArabic',
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  if (listening)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 8,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF415A36).withOpacity(0.85),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text('بسمعك…',
                              style: TextStyle(
                                  fontFamily: 'IBMPlexSansArabic',
                                  fontSize: 11.5,
                                  color: const Color(0xFFFBF9F1))),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  /// The printed lines of the ayah he is on, as rectangles in the plate's own
  /// fractions. When two ayat share a printed line the line is washed once,
  /// which is how the page has them.
  List<Rect> _bands(AyahMap map) {
    final at = current;
    if (at == null) return const <Rect>[];
    final out = <Rect>[];
    final lines =
        map.linesOf(page, AyahRef(surah: surah, ayah: firstAyah + at)).toList()
          ..sort();
    for (final line in lines) {
      final band = map.bandOf(page, line);
      if (band == null) continue;
      out.add(Rect.fromLTRB(0.115, band[0], 0.885, band[1]));
    }
    return out;
  }
}
