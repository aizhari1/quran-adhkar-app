import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The ring the counter is drawn in, with a break in it.
///
/// A track, a gap, then the fill: the fill sits inside the hollow and its ends
/// are rounded, and the track starts a little after the fill ends so the two
/// never touch. That break is the «تجويف» the reference bar carries, and it is
/// in the reference screenshot is drawn.
class GapRing extends StatelessWidget {
  const GapRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = 240,
    this.stroke = 14,
    this.gapDegrees = 26,
    this.trackColor,
    this.fillColor,
  });

  /// 0 to 1.
  final double progress;
  final Widget child;
  final double size;
  final double stroke;

  /// How far the track stands off the fill, in degrees.
  final double gapDegrees;
  final Color? trackColor;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _GapRingPainter(
            progress: progress.clamp(0, 1),
            stroke: stroke,
            gap: gapDegrees * math.pi / 180,
            track: trackColor ?? AppColors.glassBorder,
            fill: fillColor ?? AppColors.mutedGold,
          ),
          child: Center(child: child),
        ),
      );
}

class _GapRingPainter extends CustomPainter {
  _GapRingPainter({
    required this.progress,
    required this.stroke,
    required this.gap,
    required this.track,
    required this.fill,
  });

  final double progress;
  final double stroke;
  final double gap;
  final Color track;
  final Color fill;

  static const double _start = -math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (math.min(size.width, size.height) - stroke) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    // A single tap must read as a head on the ring, not a stray mark.
    const minSweep = 10 * math.pi / 180;
    final sweep = progress > 0
        ? math.max(2 * math.pi * progress, minSweep)
        : 0.0;

    // The fill first, so the track can stand off its end.
    if (progress > 0) {
      canvas.drawArc(rect, _start, sweep, false, paint..color = fill);
    }
    // One break, at the fill's leading end: the track runs from just after the
    // fill all the way round to where the fill began, the way the bar in the reference
    // screenshot leaves a hollow only in front of its fill. A second break
    // behind the fill would make a short fill look like a detached blob.
    final trackStart = _start + sweep + (progress > 0 ? gap : 0);
    final trackSweep = 2 * math.pi - sweep - (progress > 0 ? gap : 0);
    if (trackSweep > 0.01) {
      canvas.drawArc(rect, trackStart, trackSweep, false, paint..color = track);
    }
  }

  @override
  bool shouldRepaint(_GapRingPainter old) =>
      old.progress != progress ||
      old.stroke != stroke ||
      old.gap != gap ||
      old.track != track ||
      old.fill != fill;
}
