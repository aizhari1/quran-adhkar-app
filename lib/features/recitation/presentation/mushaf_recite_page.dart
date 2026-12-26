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
                _BlankLeaf(width: width, height: height, onStart: onStart),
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

/// The blank leaf: the page's own frame stays, the text area is covered, and
/// the only thing on it is the button that starts the recitation.
class _BlankLeaf extends StatelessWidget {
  const _BlankLeaf(
      {required this.width, required this.height, required this.onStart});

  final double width;
  final double height;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => Positioned(
        // Inside the printed frame: the ornament stays visible all round, and
        // only the text column is blanked.
        left: width * 0.115,
        right: width * 0.115,
        top: height * 0.10,
        bottom: height * 0.115,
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
      // The printed line under a revealed ayah is covered first: our text is
      // written on a clean leaf, never over the print it replaces.
      child: Container(
        color: const Color(0xFFFBF9F1),
        child: ClipRect(
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              text,
              textDirection: TextDirection.rtl,
              maxLines: 2,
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
      ),
    );
  }
}
