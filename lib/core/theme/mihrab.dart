import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// The shape the app wears: a mihrab arch.
///
/// Other apps in this space stack rounded cards on a gradient. This app puts
/// its content inside an arch instead — one head drawn once and reused as the
/// top of every screen — so the app is recognisable from a single screenshot
/// before a word is read. The arch is a hairline, not a heavy frame: the paper
/// is the ground, and the line only says where the room ends.
class MihrabArch extends StatelessWidget {
  const MihrabArch({
    super.key,
    required this.child,
    this.height = 220,
    this.filled = true,
    this.inset = 22,
    this.padding = const EdgeInsets.fromLTRB(34, 54, 34, 20),
  });

  final Widget child;
  final double height;

  /// A faint wash inside the arch. Off for arches that sit on a card.
  final bool filled;

  /// How far the niche sits from the screen edge. A mihrab is a niche, not a
  /// dome: the walls are inside the room, so the arch is inset rather than
  /// bleeding to the edge.
  final double inset;

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _ArchPainter(filled: filled, inset: inset),
        child: Padding(
          padding: padding,
          child: Align(alignment: Alignment.bottomCenter, child: child),
        ),
      ),
    );
  }
}

class _ArchPainter extends CustomPainter {
  _ArchPainter({required this.filled, required this.inset});

  final bool filled;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // The point of the arch gets its own air above it; a head that touches the
    // status bar reads as a mistake rather than as a niche.
    const top = 9.0;
    final h = size.height - top;
    final spring = h * 0.64;
    canvas.save();
    canvas.translate(0, top); // where the curve leaves the wall
    // The control point sits close under the apex, which is what makes the two
    // halves meet in a point instead of rounding into a dome.
    final k = spring * 0.10;
    final path = Path()
      ..moveTo(inset, h)
      ..lineTo(inset, spring)
      ..quadraticBezierTo(inset, k, w / 2, 0)
      ..quadraticBezierTo(w - inset, k, w - inset, spring)
      ..lineTo(w - inset, h);

    if (filled) {
      final rect = Rect.fromLTWH(inset, 0, w - inset * 2, h);
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.isDark
                ? const [Color(0x14D9B569), Color(0x00D9B569)]
                : const [Color(0x14A8842C), Color(0x00A8842C)],
          ).createShader(rect),
      );
    }

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = AppColors.mutedGold.withOpacity(0.55);
    canvas.drawPath(path, stroke);

    // A second, inner rule: two lines a hair apart is what makes the head read
    // as drawn rather than as a rounded box.
    final inner = Path()
      ..moveTo(inset + 6, h)
      ..lineTo(inset + 6, spring + 2)
      ..quadraticBezierTo(inset + 6, k + 7, w / 2, 7)
      ..quadraticBezierTo(w - inset - 6, k + 7, w - inset - 6, spring + 2)
      ..lineTo(w - inset - 6, h);
    canvas.drawPath(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = AppColors.mutedGold.withOpacity(0.28),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArchPainter old) =>
      old.filled != filled || old.inset != inset;
}

/// The screen head: an arch, a title, and one line under it.
class MihrabHead extends StatelessWidget {
  const MihrabHead({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.height = 232,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final double height;

  @override
  Widget build(BuildContext context) {
    return MihrabArch(
      height: height,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (eyebrow != null) ...[
            Text(
              eyebrow!,
              style: AppTypography.ui(11,
                  weight: FontWeight.w500,
                  color: AppColors.mutedGold,
                  height: 1.2),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.arabicTitle(fontSize: 30, weight: FontWeight.w600),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: AppTypography.ui(12.5, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 12),
          _Ornament(),
        ],
      ),
    );
  }
}

/// Three strokes: the small mark that closes a head.
class _Ornament extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final gold = AppColors.mutedGold.withOpacity(0.6);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 26, height: 0.9, color: gold),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Transform.rotate(
            angle: 0.785398, // 45°, a diamond
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                border: Border.all(color: gold, width: 0.9),
              ),
            ),
          ),
        ),
        Container(width: 26, height: 0.9, color: gold),
      ],
    );
  }
}

/// A row in the manuscript margin: a hairline, the label, and its number in
/// Arabic-Indic digits. Used wherever a list would otherwise be a card.
class MarginRow extends StatelessWidget {
  const MarginRow({
    super.key,
    required this.number,
    required this.label,
    this.trailing,
    this.onTap,
  });

  final String number;
  final String label;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Text(
              number,
              style: AppTypography.ui(12,
                  weight: FontWeight.w500, color: AppColors.mutedGold, height: 1.1),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: AppTypography.ui(15, color: AppColors.textPrimary, height: 1.3),
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: AppTypography.ui(12, color: AppColors.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}

/// The line that names where the reader is, under a head.
class PlaceLine extends StatelessWidget {
  const PlaceLine({
    super.key,
    required this.place,
    this.note,
    this.onTap,
  });

  final String place;

  /// The honest state when the place is not known: why, in the user's words.
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.place_outlined,
                size: 14, color: AppColors.mutedGold.withOpacity(0.9)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                note ?? place,
                textAlign: TextAlign.center,
                style: AppTypography.ui(12.5,
                    color: note == null
                        ? AppColors.textSecondary
                        : AppColors.warning),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
