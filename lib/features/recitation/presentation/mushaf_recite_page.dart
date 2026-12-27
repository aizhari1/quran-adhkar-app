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

class MushafRecitePage extends StatefulWidget {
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
    this.cover = false,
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

  /// The ayah he is reciting now, washed in yellow. Used by the listener, where
  /// the whole page is shown and only the line he is on is marked.
  final int? current;

  /// «سمّع لنفسك» covers the print until the reader uncovers each ayah himself.
  /// That is the opposite of the listener's page on purpose: there, the page is
  /// what he is reading from; here, the page is what he is reciting from memory
  /// and must not see until he checks himself.
  final bool cover;

  @override
  State<MushafRecitePage> createState() => _MushafRecitePageState();
}

class _MushafRecitePageState extends State<MushafRecitePage> {
  /// Asked for once, not on every build.
  ///
  /// This used to be `future: AyahMap.load()` inside build, so every rebuild
  /// handed the FutureBuilder a fresh future and put it back to waiting with no
  /// data. A page that rebuilds while the map is being re-asked never has the
  /// ayah bands, and in cover mode that is a page with its text hidden and
  /// nothing revealed: the ayah does not appear.
  late final Future<AyahMap> _mapFuture = AyahMap.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AyahMap>(
      future: _mapFuture,
      builder: (context, snapshot) {
        final map = snapshot.data;
        return LayoutBuilder(builder: (context, box) {
          final width = box.maxWidth;
          final height = box.maxHeight;
          var w = width;
          var h = w / MushafRecitePage.plateAspect;
          if (h > height) {
            h = height;
            w = h * MushafRecitePage.plateAspect;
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
                  Image.asset('assets/mushaf/p${widget.page}.webp',
                      fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                  // The leaf: the page's own paper over the text column, so an
                  // uncovered ayah reads as this page unprinted rather than as
                  // a box laid over it.
                  if (widget.cover && span != null)
                    Positioned(
                      left: w * 0.03,
                      right: w * 0.03,
                      top: (span[0] - 0.008) * h,
                      bottom: (1 - span[1] - 0.008) * h,
                      child: IgnorePointer(
                        child: Container(color: const Color(0xFFFFFFFF)),
                      ),
                    ),
                  if (widget.cover && widget.started && bands.isNotEmpty)
                    ClipPath(
                      clipper: _BandClipper(bands),
                      child: Image.asset('assets/mushaf/p${widget.page}.webp',
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.medium),
                    ),
                  // The ayah he is on, washed in the colour the app uses for a
                  // mark, so the eye lands on the line he is reciting without
                  // anything being taken off the page.
                  if (!widget.cover && widget.started && bands.isNotEmpty)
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
                  if (!widget.started)
                    Center(
                      child: FilledButton(
                        onPressed: widget.onStart,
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
                  if (widget.listening)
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
    if (!widget.cover) {
      final at = widget.current;
      if (at == null) return const <Rect>[];
      final out = <Rect>[];
      final lines = map
          .linesOf(widget.page, AyahRef(surah: widget.surah, ayah: widget.firstAyah + at))
          .toList()
        ..sort();
      for (final line in lines) {
        final band = map.bandOf(widget.page, line);
        if (band == null) continue;
        out.add(Rect.fromLTRB(0.115, band[0], 0.885, band[1]));
      }
      return out;
    }
    // Uncovered: a printed line appears when every ayah on it has been
    // uncovered, so the page never shows half a printed line.
    final lines = <int, List<int>>{};
    for (var i = 0; i < widget.ayahs.length; i++) {
      final found = map.linesOf(widget.page,
          AyahRef(surah: widget.surah, ayah: widget.firstAyah + i));
      for (final line in found) {
        lines.putIfAbsent(line, () => <int>[]).add(i);
      }
    }
    final out = <Rect>[];
    final keys = lines.keys.toList()..sort();
    for (final line in keys) {
      if (!lines[line]!.every(widget.revealed.contains)) continue;
      final band = map.bandOf(widget.page, line);
      if (band == null) continue;
      out.add(Rect.fromLTRB(0.115, band[0], 0.885, band[1]));
    }
    return out;
  }

  /// The vertical extent of the printed text column, from the page's own line
  /// bands: the leaf covers the lines only, so the frame and the surah header
  /// stay exactly where the print has them.
  List<double>? _textSpan(AyahMap map) {
    double? top;
    double? bottom;
    for (var line = 1; line <= 20; line++) {
      final band = map.bandOf(widget.page, line);
      if (band == null) continue;
      top = top == null ? band[0] : (band[0] < top ? band[0] : top);
      bottom = bottom == null ? band[1] : (band[1] > bottom ? band[1] : bottom);
    }
    if (top == null || bottom == null) return null;
    return [top, bottom];
  }
}

class _BandClipper extends CustomClipper<Path> {
  _BandClipper(this.bands);

  final List<Rect> bands;

  @override
  Path getClip(Size size) {
    final path = Path();
    for (final band in bands) {
      path.addRect(Rect.fromLTRB(band.left * size.width, band.top * size.height,
          band.right * size.width, band.bottom * size.height));
    }
    return path;
  }

  @override
  bool shouldReclip(_BandClipper oldClipper) => true;
}
