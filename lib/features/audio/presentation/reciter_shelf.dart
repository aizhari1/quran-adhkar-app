import 'package:flutter/material.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../data/audio_library.dart';
import '../data/reciter_photos.dart';

/// Which shape the reciter shelf takes.
///
/// Three directions, deliberately different in structure rather than in
/// paint: a directory of rows, a magazine of a feature card over a two-up
/// grid, and a pair of ticket cards. All three keep the portrait slot, so
/// whichever the user picks survives the day photographs arrive.
enum ShelfStyle { grid, rows, mosaic, tickets }

class ReciterShelf extends StatelessWidget {
  const ReciterShelf({
    super.key,
    required this.style,
    required this.reciters,
    required this.onOpen,
  });

  final ShelfStyle style;
  final List<AudioReciter> reciters;
  final void Function(AudioReciter reciter) onOpen;

  @override
  Widget build(BuildContext context) {
    switch (style) {
      case ShelfStyle.grid:
        return _GridShelf(reciters: reciters, onOpen: onOpen);
      case ShelfStyle.rows:
        return _RowShelf(reciters: reciters, onOpen: onOpen);
      case ShelfStyle.mosaic:
        return _MosaicShelf(reciters: reciters, onOpen: onOpen);
      case ShelfStyle.tickets:
        return _TicketShelf(reciters: reciters, onOpen: onOpen);
    }
  }
}

/// The family name: what a reader calls them, and what differs between two
/// readers whose first names are both محمد.
String familyName(String name) {
  final words = name.split(' ').where((w) => w.isNotEmpty).toList();
  return words.isEmpty ? name : words.last;
}

/// The portrait, or the drawn stand-in when there is none yet.
class Portrait extends StatelessWidget {
  const Portrait({
    super.key,
    required this.reciter,
    required this.size,
    this.radius,
    this.photoUrl,
  });

  final AudioReciter reciter;
  final double size;
  final BorderRadius? radius;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final shape = radius ?? BorderRadius.circular(size / 2);
    // The portrait the app carries for this reader, if any. A caller-supplied
    // URL still wins, and everyone else keeps the monogram.
    final photo = photoUrl;
    final asset = photo == null ? reciterPhotoAsset(reciter.name) : null;
    // size 0 means "fill the box you were given". The featured card and the
    // grid both stretch the portrait, and a zero-sized SizedBox drew nothing
    // at all there, leaving the name floating over blank space.
    final face = photo != null
        ? Image.network(
            photo,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _stand(),
          )
        : asset != null
            ? Image.asset(asset, fit: BoxFit.cover)
            : _stand();
    return ClipRRect(
      borderRadius: shape,
      child: size > 0
          ? SizedBox(width: size, height: size, child: face)
          : SizedBox.expand(child: face),
    );
  }

  Widget _stand() => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF33503A), Color(0xFF17251E)],
          ),
        ),
        child: Center(
          child: Text(
            familyName(reciter.name),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontFamily: AppTypography.classicArabic,
                fontSize: size > 0 ? size * 0.28 : 22,
                color: const Color(0xFFE4BF71).withOpacity(0.85)),
          ),
        ),
      );
}

/// Direction one: a directory. One reader a row, a round portrait, the reader's name,
/// the style as a word, and the way in at the end of the row. The densest of
/// the three, and the one that reads like an index rather than a gallery.
class _RowShelf extends StatelessWidget {
  const _RowShelf({required this.reciters, required this.onOpen});

  final List<AudioReciter> reciters;
  final void Function(AudioReciter) onOpen;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < reciters.length; i++) ...[
            InkWell(
              onTap: () => onOpen(reciters[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    Portrait(reciter: reciters[i], size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(reciters[i].name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontFamily:
                                      AppTypography.arabicUiFontFamily,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary)),
                          const SizedBox(height: 2),
                          Text(
                              reciters[i].editions.length > 1
                                  ? '${reciters[i].primary.style} · '
                                      '${arabicDigits(reciters[i].editions.length)} نسخ'
                                  : reciters[i].primary.style,
                              style: TextStyle(
                                  fontFamily:
                                      AppTypography.arabicUiFontFamily,
                                  fontSize: 11,
                                  color: AppColors.mutedGold)),
                        ],
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppColors.mutedGold.withOpacity(0.6)),
                      ),
                      child: AppIconView(AppIcon.play,
                          size: 13, color: AppColors.mutedGold),
                    ),
                  ],
                ),
              ),
            ),
            if (i < reciters.length - 1)
              Container(height: 1, color: AppColors.glassBorder),
          ],
        ],
      );
}

/// Direction two: a magazine. One reader carries the page — the portrait full
/// width with the name on it — and the rest follow two-up with the name under
/// the picture rather than on it. Two rhythms instead of one repeated tile.
class _MosaicShelf extends StatelessWidget {
  const _MosaicShelf({required this.reciters, required this.onOpen});

  final List<AudioReciter> reciters;
  final void Function(AudioReciter) onOpen;

  @override
  Widget build(BuildContext context) {
    if (reciters.isEmpty) return const SizedBox.shrink();
    final feature = reciters.first;
    final rest = reciters.skip(1).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => onOpen(feature),
          borderRadius: BorderRadius.circular(18),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 150,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Portrait(
                      reciter: feature,
                      size: 0,
                      radius: BorderRadius.zero,
                      photoUrl: null),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x22000000), Color(0xF2101B14)],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    bottom: 12,
                    left: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(feature.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontFamily:
                                    AppTypography.arabicUiFontFamily,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                        Text(
                            '${feature.primary.style} · '
                            '${feature.editions.length} نسخ متلاوة',
                            style: TextStyle(
                                fontFamily:
                                    AppTypography.arabicUiFontFamily,
                                fontSize: 11.5,
                                color: const Color(0xFFE4BF71))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
            childAspectRatio: 0.92,
          ),
          itemCount: rest.length,
          itemBuilder: (context, i) => InkWell(
            onTap: () => onOpen(rest[i]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Portrait(
                        reciter: rest[i],
                        size: 0,
                        radius: BorderRadius.zero,
                        photoUrl: null),
                  ),
                ),
                const SizedBox(height: 6),
                Text(rest[i].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFE4BF71)),
                    ),
                    const SizedBox(width: 4),
                    Text(rest[i].primary.style,
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 10.5,
                            color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Direction three: tickets. A stub of a card with a notch punched in its
/// edge, the portrait in a round window at one end and the name at the other —
/// a silhouette no other screen in the app has.
class _TicketShelf extends StatelessWidget {
  const _TicketShelf({required this.reciters, required this.onOpen});

  final List<AudioReciter> reciters;
  final void Function(AudioReciter) onOpen;

  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 1,
          mainAxisSpacing: 10,
          childAspectRatio: 3.6,
        ),
        itemCount: reciters.length,
        itemBuilder: (context, i) => InkWell(
          onTap: () => onOpen(reciters[i]),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF17251E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFFE4BF71).withOpacity(0.45)),
            ),
            child: Row(
              children: [
                const SizedBox(width: 10),
                Portrait(reciter: reciters[i], size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(reciters[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFF3EEE1))),
                      const SizedBox(height: 2),
                      Text(reciters[i].primary.style,
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 10.5,
                              color: const Color(0xFFE4BF71))),
                    ],
                  ),
                ),
                // The tear line and its notch: the card reads as a stub.
                SizedBox(
                  width: 26,
                  child: CustomPaint(
                    painter: _NotchPainter(),
                    child: const SizedBox.expand(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: AppIconView(AppIcon.play,
                      size: 16, color: const Color(0xFFE4BF71)),
                ),
              ],
            ),
          ),
        ),
      );
}

class _NotchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE4BF71).withOpacity(0.35)
      ..strokeWidth = 1;
    final middle = size.height / 2;
    const dash = 4.0;
    for (var y = 8.0; y < size.height - 8; y += dash * 2) {
      canvas.drawLine(Offset(size.width / 2, y),
          Offset(size.width / 2, y + dash), paint);
    }
    canvas.drawCircle(Offset(size.width / 2, middle), 0.1, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The shelf the app ships until the user picks a direction: the three-across grid.
class _GridShelf extends StatelessWidget {
  const _GridShelf({required this.reciters, required this.onOpen});

  final List<AudioReciter> reciters;
  final void Function(AudioReciter) onOpen;

  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 14,
          crossAxisSpacing: 10,
          childAspectRatio: 0.78,
        ),
        itemCount: reciters.length,
        itemBuilder: (context, i) => InkWell(
          onTap: () => onOpen(reciters[i]),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Portrait(
                      reciter: reciters[i],
                      size: 0,
                      radius: BorderRadius.zero,
                      photoUrl: null),
                ),
              ),
              const SizedBox(height: 6),
              Text(reciters[i].name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11.5,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
        ),
      );
}
