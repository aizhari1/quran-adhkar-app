/// Recitation on the printed page.
///
/// The plate is our own 604-page mushaf image. Before the reader starts, the
/// text area is covered with a blank leaf and one button. As the model confirms
/// words, the ayah they belong to is written back onto the page — in our own
/// type, from our own Quran text, at the vertical band the page's measured
/// lines give for that ayah. The printed page is never redrawn and never
/// replaced by a transcript.
library;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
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
  });

  final int page;
  final int surah;
  final List<String> ayahs;

  /// Which ayahs the model has confirmed, by index in [ayahs].
  final Set<int> revealed;
  final bool started;
  final bool listening;
  final VoidCallback onStart;
  final int firstAyah;

  /// The vertical extent of the printed text column, from the page's own line
  /// bands: the leaf covers the lines and nothing else, so the frame and the
  /// surah header stay exactly where the print has them.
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AyahMap>(
      future: AyahMap.load(),
      builder: (context, snapshot) {
        final map = snapshot.data;
        return LayoutBuilder(builder: (context, box) {
          final width = box.maxWidth;
          final height = box.maxHeight;
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/mushaf/p$page.webp',
                  fit: BoxFit.contain, filterQuality: FilterQuality.medium),
              if (!started)
                _BlankLeaf(
                    width: width,
                    height: height,
                    onStart: onStart,
                    span: map == null ? null : _textSpan(map)),
              // Once he starts, the column stays a clean leaf: only the ayat he
              // has recited are written on it, so the printed lines never peek
              // out from under the text that replaces them.
              if (started && map != null)
                _Leaf(span: _textSpan(map), width: width, height: height),
              if (started && map != null)
                for (var i = 0; i < ayahs.length; i++)
                  if (revealed.contains(i))
                    _RevealedAyah(
                      map: map,
                      page: page,
                      surah: surah,
                      ayah: firstAyah + i,
                      text: ayahs[i],
                      width: width,
                      height: height,
                    ),
              if (listening)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 8,
                  child: Center(
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.deepEmerald.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text('بسمعك…',
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 11.5,
                              color: AppColors.cream)),
                    ),
                  ),
                ),
            ],
          );
        });
      },
    );
  }
}

/// The cream leaf over the printed text column, with nothing on it.
class _Leaf extends StatelessWidget {
  const _Leaf({required this.span, required this.width, required this.height});
  final List<double>? span;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Positioned(
        left: width * 0.115,
        right: width * 0.115,
        top: span == null ? height * 0.115 : span![0] * height,
        bottom: span == null ? height * 0.10 : (1 - span![1]) * height,
        child: Container(color: const Color(0xFFFBF9F1)),
      );
}

/// The blank leaf: the page's own frame stays, the text area is covered, and
/// the only thing on it is the button that starts the recitation.
class _BlankLeaf extends StatelessWidget {
  const _BlankLeaf(
      {required this.width,
      required this.height,
      required this.onStart,
      this.span});

  final double width;
  final double height;
  final VoidCallback onStart;

  /// The printed text column as fractions of the page height, when the page
  /// data gives it.
  final List<double>? span;

  @override
  Widget build(BuildContext context) {
    final top = span == null ? height * 0.115 : span![0] * height;
    final bottom = span == null ? height * 0.10 : (1 - span![1]) * height;
    return Positioned(
        // Inside the printed frame: the ornament stays visible all round, and
        // only the text column is blanked.
        left: width * 0.115,
        right: width * 0.115,
        top: top,
        bottom: bottom,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFBF9F1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: FilledButton(
              onPressed: onStart,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.deepEmerald,
                foregroundColor: AppColors.cream,
                padding:
                    const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
              ),
              child: Text('ابدأ التلاوة',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      );
  }
}

class _RevealedAyah extends StatelessWidget {
  const _RevealedAyah({
    required this.map,
    required this.page,
    required this.surah,
    required this.ayah,
    required this.text,
    required this.width,
    required this.height,
  });

  final AyahMap map;
  final int page;
  final int surah;
  final int ayah;
  final String text;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final lines = map.linesOf(page, AyahRef(surah: surah, ayah: ayah));
    if (lines.isEmpty) {
      // The ayah is printed on another page of the surah; there is no band to
      // put it on, and writing it in the wrong place would be worse than not
      // writing it here.
      return const SizedBox.shrink();
    }
    final top = map.bandOf(page, lines.first) ?? [0.0, 0.0];
    final bottom = map.bandOf(page, lines.last) ?? [0.0, 0.0];
    final y0 = top[0] * height;
    final y1 = bottom[1] * height;
    final bandHeight = (y1 - y0).clamp(18.0, height);
    // The printed page keeps a margin inside the frame; the text is laid into
    // the same column so it reads as written on the leaf, not floating over it.
    final inset = width * 0.085;
    return Positioned(
      left: inset,
      right: inset,
      top: y0,
      height: bandHeight,
      child: ClipRect(
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              text,
              textDirection: TextDirection.rtl,
              maxLines: 3,
              style: TextStyle(
                fontFamily: AppTypography.quranFontFamily,
                fontSize: bandHeight * 0.72,
                height: 1.35,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
