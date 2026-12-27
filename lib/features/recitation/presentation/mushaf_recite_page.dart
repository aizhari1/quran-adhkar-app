/// Recitation on the printed page.
///
/// The plate is our own 604-page mushaf image. Before the reader starts, the
/// text column is covered with a blank leaf and one button. As the model
/// confirms an ayah, the printed page is revealed through the lines that ayah
/// is printed on — the same pixels, at the same weight and the same size as the
/// print, because nothing is redrawn. Two ayat that share a printed line are
/// revealed together, which is how the page has them.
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
          final span = map == null ? null : _textSpan(map);
          return Center(
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/mushaf/p$page.webp',
                      fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                  // The text column is blank until he starts, and stays blank
                  // wherever he has not yet recited.
                  Positioned(
                    // The printed page's own paper is pure white, so a white
                    // leaf over the text column is invisible as an object: the
                    // only thing that changes is that the print is not there.
                    left: w * 0.03,
                    right: w * 0.03,
                    top: span == null ? h * 0.30 : (span[0] - 0.008) * h,
                    bottom: span == null ? h * 0.28 : (1 - span[1] - 0.008) * h,
                    // The page's own paper, not the app's cream: an empty
                    // column has to read as this page unprinted, not as a box
                    // laid over it.
                    child: Container(color: const Color(0xFFFFFFFF)),
                  ),
                  if (started && bands.isNotEmpty)
                    ClipPath(
                      clipper: _BandClipper(bands),
                      child: Image.asset('assets/mushaf/p$page.webp',
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.medium),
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

  /// The vertical extent of the printed text column, from the page's own line
  /// bands: the leaf covers the lines only, so the frame and the surah header
  /// stay exactly where the print has them.
  List<double>? _textSpan(AyahMap map) {
    double? top;
    double? bottom;
    for (var line = 1; line <= 20; line++) {
      final band = map.bandOf(page, line);
      if (band == null) continue;
      top = top == null ? band[0] : (band[0] < top ? band[0] : top);
      bottom = bottom == null ? band[1] : (band[1] > bottom ? band[1] : bottom);
    }
    if (top == null || bottom == null) return null;
    return [top, bottom];
  }

  /// The printed lines to reveal, as rectangles in the plate's own fractions.
  /// A line is revealed when every ayah on it has been confirmed, so the page
  /// never shows half a printed line.
  List<Rect> _bands(AyahMap map) {
    final lines = <int, List<List<int>>>{};
    for (var i = 0; i < ayahs.length; i++) {
      final found =
          map.linesOf(page, AyahRef(surah: surah, ayah: firstAyah + i));
      for (final line in found) {
        lines.putIfAbsent(line, () => <List<int>>[]).add([i]);
      }
    }
    final out = <Rect>[];
    final keys = lines.keys.toList()..sort();
    for (final line in keys) {
      final carried = lines[line]!;
      final allRevealed = carried.every((entry) =>
          revealed.contains(entry.first) || entry.first == current);
      if (!allRevealed) continue;
      final band = map.bandOf(page, line);
      if (band == null) continue;
      out.add(Rect.fromLTRB(0.115, band[0], 0.885, band[1]));
    }
    return out;
  }
}

class _BandClipper extends CustomClipper<Path> {
  _BandClipper(this.bands);

  final List<Rect> bands;

  @override
  Path getClip(Size size) {
    final path = Path();
    for (final band in bands) {
      path.addRect(Rect.fromLTRB(
        band.left * size.width,
        band.top * size.height,
        band.right * size.width,
        band.bottom * size.height,
      ));
    }
    return path;
  }

  @override
  bool shouldReclip(_BandClipper oldClipper) => true;
}
