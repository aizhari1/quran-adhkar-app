import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The app's own icon set: one 24-unit grid, one stroke weight, round caps and
/// joins, so the tab bar and the adhkar grid read as one hand.
enum AppIcon {
  home,
  sections,
  compass,
  picture,
  quran,
  adhkar,
  tasbeeh,
  prayer,
  sun,
  moon,
  sleep,
  sunrise,
  sunLow,
  water,
  waterIn,
  waterOut,
  house,
  houseIn,
  houseOut,
  mosqueDoor,
  cloth,
  sujud,
  rukoo,
  standing,
  beads,
  heart,
  grave,
  cloud,
  food,
  kaaba,
  pin,
  travel,
  market,
  ring,
  flame,
  star,
  calendar,
  mushafOpen,
  back,
  next,
  play,
  share,
  stop,
  mic,
  more,
  bookmark,
  flag,
  search,
  indexList,
  gear,
  plus,
  chevron,
  headphones,
  textSize,
  reset,
  download,
  check,
  trash,
  pause,
}

class AppIconView extends StatelessWidget {
  const AppIconView(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = 1.7,
    this.filled = false,
  });

  final AppIcon icon;
  final double size;
  final Color? color;
  final double strokeWidth;

  /// Fills the shape as well as stroking it, for active states.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final paintColor = color ?? IconTheme.of(context).color ?? Colors.black;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _AppIconPainter(
          icon: icon,
          color: paintColor,
          strokeWidth: strokeWidth,
          filled: filled,
        ),
      ),
    );
  }
}

class _AppIconPainter extends CustomPainter {
  _AppIconPainter({
    required this.icon,
    required this.color,
    required this.strokeWidth,
    required this.filled,
  });

  final AppIcon icon;
  final Color color;
  final double strokeWidth;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    final circles = <(Offset, double, bool)>[];

    switch (icon) {
      case AppIcon.compass:
        circles.add((const Offset(12, 12), 8.5, false));
        path
          ..moveTo(15.8, 8.2)
          ..lineTo(13.7, 13.7)
          ..lineTo(8.2, 15.8)
          ..lineTo(10.3, 10.3)
          ..close();
      case AppIcon.picture:
        path.addRRect(RRect.fromRectAndRadius(
            const Rect.fromLTRB(3.4, 4.6, 20.6, 19.4),
            const Radius.circular(2.5)));
        circles.add((const Offset(15.7, 9), 1.4, false));
        path
          ..moveTo(4, 16.2)
          ..lineTo(9, 11.7)
          ..lineTo(13, 15.4)
          ..lineTo(16, 13.5)
          ..lineTo(20.1, 17.1);
      case AppIcon.sections:
        for (final y in [4.0, 13.0]) {
          for (final x in [4.0, 13.0]) {
            path.addRRect(RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, 7, 7), const Radius.circular(1.8)));
          }
        }
      case AppIcon.home:
        path
          ..moveTo(3.9, 11.2)
          ..lineTo(12, 4.2)
          ..lineTo(20.1, 11.2)
          ..moveTo(6.2, 10.4)
          ..lineTo(6.2, 18.6)
          ..arcToPoint(const Offset(7.4, 19.8),
              radius: const Radius.circular(1.2))
          ..lineTo(16.6, 19.8)
          ..arcToPoint(const Offset(17.8, 18.6),
              radius: const Radius.circular(1.2))
          ..lineTo(17.8, 10.4)
          ..moveTo(10.2, 19.8)
          ..lineTo(10.2, 14.8)
          ..lineTo(13.8, 14.8)
          ..lineTo(13.8, 19.8);
      case AppIcon.quran:
        path
          ..moveTo(12, 7.4)
          ..cubicTo(10, 5.9, 7.5, 5.5, 4.6, 5.7)
          ..lineTo(4.6, 17.4)
          ..cubicTo(7.5, 17.2, 10, 17.6, 12, 18.9)
          ..cubicTo(14, 17.6, 16.5, 17.2, 19.4, 17.4)
          ..lineTo(19.4, 5.7)
          ..cubicTo(16.5, 5.5, 14, 5.9, 12, 7.4)
          ..moveTo(12, 7.4)
          ..lineTo(12, 18.9);
      case AppIcon.adhkar:
        // A strand of prayer beads with its tassel: an arc of beads reads as
        // dhikr at 20px, where a ring of dots collapsed into a sparkle.
        for (var i = 0; i < 7; i++) {
          final a = math.pi + i * math.pi / 6;
          circles.add((
            Offset(12 + 6.6 * math.cos(a), 11.2 + 6.6 * math.sin(a)),
            1.15,
            false,
          ));
        }
        path
          ..moveTo(5.4, 11.2)
          ..cubicTo(5.4, 15.4, 8.4, 18.2, 12, 18.2)
          ..cubicTo(15.6, 18.2, 18.6, 15.4, 18.6, 11.2)
          ..moveTo(12, 18.4)
          ..lineTo(12, 20.6)
          ..moveTo(10.4, 20.6)
          ..lineTo(13.6, 20.6);
      case AppIcon.tasbeeh:
        circles.add((const Offset(12, 12.4), 6.4, false));
        circles.add((const Offset(12, 12.4), 1.5, true));
        path
          ..moveTo(12, 6)
          ..lineTo(12, 3.4)
          ..moveTo(9.9, 3.4)
          ..lineTo(14.1, 3.4);
      case AppIcon.prayer:
        circles.add((const Offset(4.4, 9.4), 0.9, true));
        circles.add((const Offset(19.6, 9.4), 0.9, true));
        path
          ..moveTo(3.2, 20.2)
          ..lineTo(20.8, 20.2)
          ..moveTo(7, 20.2)
          ..lineTo(7, 13)
          ..cubicTo(7, 9.4, 9.3, 7.1, 12, 7.1)
          ..cubicTo(14.7, 7.1, 17, 9.4, 17, 13)
          ..lineTo(17, 20.2)
          ..moveTo(12, 7.1)
          ..lineTo(12, 4.2)
          ..moveTo(4.4, 20.2)
          ..lineTo(4.4, 10.4)
          ..moveTo(19.6, 20.2)
          ..lineTo(19.6, 10.4);
      case AppIcon.sun:
        circles.add((const Offset(12, 12), 3.5, false));
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          path
            ..moveTo(12 + 5.7 * math.cos(a), 12 + 5.7 * math.sin(a))
            ..lineTo(12 + 7.9 * math.cos(a), 12 + 7.9 * math.sin(a));
        }
      case AppIcon.moon:
        path
          ..moveTo(15.4, 4.7)
          ..arcToPoint(const Offset(15.4, 19.3),
              radius: const Radius.circular(7.6), clockwise: false)
          ..arcToPoint(const Offset(15.4, 4.7),
              radius: const Radius.circular(6.1));
      case AppIcon.sleep:
        path
          ..moveTo(12.6, 5.4)
          ..arcToPoint(const Offset(12.6, 17.4),
              radius: const Radius.circular(6.4), clockwise: false)
          ..arcToPoint(const Offset(12.6, 5.4),
              radius: const Radius.circular(5.1))
          ..moveTo(15.4, 7.6)
          ..lineTo(19.4, 7.6)
          ..lineTo(15.4, 12)
          ..lineTo(19.4, 12);
      case AppIcon.sunrise:
        path
          ..moveTo(4.2, 18.8)
          ..lineTo(19.8, 18.8)
          ..moveTo(7.8, 18.8)
          ..arcToPoint(const Offset(16.2, 18.8),
              radius: const Radius.circular(4.2), clockwise: false)
          ..moveTo(12, 3.6)
          ..lineTo(12, 6.4)
          ..moveTo(5.9, 7.1)
          ..lineTo(7.6, 8.8)
          ..moveTo(18.1, 7.1)
          ..lineTo(16.4, 8.8);
      case AppIcon.sunLow:
        // A sun already on its way down: same horizon as sunrise, the disc cut
        // by it, and the rays out to the sides instead of upward.
        path
          ..moveTo(4.2, 18.6)
          ..lineTo(19.8, 18.6)
          ..moveTo(7.9, 18.6)
          ..arcToPoint(const Offset(16.1, 18.6),
              radius: const Radius.circular(4.1), clockwise: false)
          ..moveTo(2.9, 14.4)
          ..lineTo(5.4, 14.4)
          ..moveTo(18.6, 14.4)
          ..lineTo(21.1, 14.4)
          ..moveTo(5.4, 10.2)
          ..lineTo(7.2, 11.6)
          ..moveTo(18.6, 10.2)
          ..lineTo(16.8, 11.6);
      case AppIcon.water:
        path
          ..moveTo(12, 3.8)
          ..cubicTo(13.8, 7.4, 17.6, 10.6, 17.6, 14.6)
          ..arcToPoint(const Offset(6.4, 14.6),
              radius: const Radius.circular(5.6))
          ..cubicTo(6.4, 10.6, 10.2, 7.4, 12, 3.8)
          ..close();
      case AppIcon.waterIn:
        path
          ..moveTo(13.4, 5.6)
          ..cubicTo(14.8, 8.6, 17.8, 11.2, 17.8, 14.6)
          ..arcToPoint(const Offset(9, 14.6),
              radius: const Radius.circular(4.4))
          ..cubicTo(9, 11.2, 12, 8.6, 13.4, 5.6)
          ..close()
          ..moveTo(3.6, 14.4)
          ..lineTo(7.4, 14.4)
          ..moveTo(7.4, 14.4)
          ..lineTo(5.6, 12.6)
          ..moveTo(7.4, 14.4)
          ..lineTo(5.6, 16.2);
      case AppIcon.waterOut:
        path
          ..moveTo(10.6, 5.6)
          ..cubicTo(9.2, 8.6, 6.2, 11.2, 6.2, 14.6)
          ..arcToPoint(const Offset(15, 14.6),
              radius: const Radius.circular(4.4))
          ..cubicTo(15, 11.2, 12, 8.6, 10.6, 5.6)
          ..close()
          ..moveTo(16.6, 14.4)
          ..lineTo(20.4, 14.4)
          ..moveTo(20.4, 14.4)
          ..lineTo(18.6, 12.6)
          ..moveTo(20.4, 14.4)
          ..lineTo(18.6, 16.2);
      case AppIcon.houseIn:
        path
          ..moveTo(7.9, 11.4)
          ..lineTo(14, 6.2)
          ..lineTo(20.1, 11.4)
          ..moveTo(9.6, 10.8)
          ..lineTo(9.6, 18.4)
          ..arcToPoint(const Offset(10.6, 19.4),
              radius: const Radius.circular(1))
          ..lineTo(17.4, 19.4)
          ..arcToPoint(const Offset(18.4, 18.4),
              radius: const Radius.circular(1))
          ..lineTo(18.4, 10.8)
          ..moveTo(3.4, 15.4)
          ..lineTo(7.2, 15.4)
          ..moveTo(7.2, 15.4)
          ..lineTo(5.4, 13.6)
          ..moveTo(7.2, 15.4)
          ..lineTo(5.4, 17.2);
      case AppIcon.houseOut:
        path
          ..moveTo(4.6, 11.4)
          ..lineTo(10.7, 6.2)
          ..lineTo(16.8, 11.4)
          ..moveTo(6.3, 10.8)
          ..lineTo(6.3, 18.4)
          ..arcToPoint(const Offset(7.3, 19.4),
              radius: const Radius.circular(1))
          ..lineTo(14.1, 19.4)
          ..arcToPoint(const Offset(15.1, 18.4),
              radius: const Radius.circular(1))
          ..lineTo(15.1, 10.8)
          ..moveTo(17.2, 15.4)
          ..lineTo(21, 15.4)
          ..moveTo(21, 15.4)
          ..lineTo(19.2, 13.6)
          ..moveTo(21, 15.4)
          ..lineTo(19.2, 17.2);
      case AppIcon.waterIn:
        path
          ..moveTo(13.4, 5.6)
          ..cubicTo(14.8, 8.6, 17.8, 11.2, 17.8, 14.6)
          ..arcToPoint(const Offset(9, 14.6), radius: const Radius.circular(4.4))
          ..cubicTo(9, 11.2, 12, 8.6, 13.4, 5.6)
          ..close()
          ..moveTo(3.6, 14.4)
          ..lineTo(7.4, 14.4)
          ..moveTo(7.4, 14.4)
          ..lineTo(5.6, 12.6)
          ..moveTo(7.4, 14.4)
          ..lineTo(5.6, 16.2);
      case AppIcon.waterOut:
        path
          ..moveTo(10.6, 5.6)
          ..cubicTo(9.2, 8.6, 6.2, 11.2, 6.2, 14.6)
          ..arcToPoint(const Offset(15, 14.6), radius: const Radius.circular(4.4))
          ..cubicTo(15, 11.2, 12, 8.6, 10.6, 5.6)
          ..close()
          ..moveTo(16.6, 14.4)
          ..lineTo(20.4, 14.4)
          ..moveTo(20.4, 14.4)
          ..lineTo(18.6, 12.6)
          ..moveTo(20.4, 14.4)
          ..lineTo(18.6, 16.2);
      case AppIcon.houseIn:
        path
          ..moveTo(7.9, 11.4)
          ..lineTo(14, 6.2)
          ..lineTo(20.1, 11.4)
          ..moveTo(9.6, 10.8)
          ..lineTo(9.6, 18.4)
          ..arcToPoint(const Offset(10.6, 19.4),
              radius: const Radius.circular(1))
          ..lineTo(17.4, 19.4)
          ..arcToPoint(const Offset(18.4, 18.4),
              radius: const Radius.circular(1))
          ..lineTo(18.4, 10.8)
          ..moveTo(3.4, 15.4)
          ..lineTo(7.2, 15.4)
          ..moveTo(7.2, 15.4)
          ..lineTo(5.4, 13.6)
          ..moveTo(7.2, 15.4)
          ..lineTo(5.4, 17.2);
      case AppIcon.houseOut:
        path
          ..moveTo(4.6, 11.4)
          ..lineTo(10.7, 6.2)
          ..lineTo(16.8, 11.4)
          ..moveTo(6.3, 10.8)
          ..lineTo(6.3, 18.4)
          ..arcToPoint(const Offset(7.3, 19.4),
              radius: const Radius.circular(1))
          ..lineTo(14.1, 19.4)
          ..arcToPoint(const Offset(15.1, 18.4),
              radius: const Radius.circular(1))
          ..lineTo(15.1, 10.8)
          ..moveTo(17.2, 15.4)
          ..lineTo(21, 15.4)
          ..moveTo(21, 15.4)
          ..lineTo(19.2, 13.6)
          ..moveTo(21, 15.4)
          ..lineTo(19.2, 17.2);
      case AppIcon.house:
        path
          ..moveTo(3.9, 11.2)
          ..lineTo(12, 4.2)
          ..lineTo(20.1, 11.2)
          ..moveTo(6.2, 10.4)
          ..lineTo(6.2, 18.6)
          ..arcToPoint(const Offset(7.4, 19.8),
              radius: const Radius.circular(1.2))
          ..lineTo(16.6, 19.8)
          ..arcToPoint(const Offset(17.8, 18.6),
              radius: const Radius.circular(1.2))
          ..lineTo(17.8, 10.4)
          ..moveTo(12, 12.4)
          ..lineTo(12, 16.4);
      case AppIcon.mosqueDoor:
        path
          ..moveTo(4.6, 20)
          ..lineTo(19.4, 20)
          ..moveTo(7.2, 20)
          ..lineTo(7.2, 12.6)
          ..arcToPoint(const Offset(16.8, 12.6),
              radius: const Radius.circular(4.8), clockwise: false)
          ..lineTo(16.8, 20)
          ..moveTo(12, 20)
          ..lineTo(12, 15.4);
      case AppIcon.cloth:
        path
          ..moveTo(9.2, 5.1)
          ..lineTo(5.7, 6.9)
          ..lineTo(4.3, 11.2)
          ..lineTo(7.1, 12)
          ..lineTo(7.1, 19.5)
          ..lineTo(16.9, 19.5)
          ..lineTo(16.9, 12)
          ..lineTo(19.7, 11.2)
          ..lineTo(18.3, 6.9)
          ..lineTo(14.8, 5.1)
          ..arcToPoint(const Offset(9.2, 5.1),
              radius: const Radius.circular(3), clockwise: false);
      case AppIcon.sujud:
        circles.add((const Offset(16.6, 14.3), 2.0, true));
        path
          ..moveTo(3.6, 19.9)
          ..lineTo(20.4, 19.9)
          ..moveTo(6.8, 19.9)
          ..cubicTo(7.4, 15.6, 10.8, 12.6, 15.2, 13.3)
          ..moveTo(16.6, 16.3)
          ..lineTo(16.6, 19.9);
      case AppIcon.rukoo:
        circles.add((const Offset(18.4, 12.4), 1.9, true));
        path
          ..moveTo(3.8, 19.9)
          ..lineTo(20.2, 19.9)
          ..moveTo(10.4, 19.9)
          ..lineTo(10.4, 12.6)
          ..lineTo(16.4, 12.6)
          ..moveTo(10.4, 12.6)
          ..lineTo(13.2, 16.8);
      case AppIcon.standing:
        circles.add((const Offset(12, 6.6), 2.0, true));
        path
          ..moveTo(3.8, 19.9)
          ..lineTo(20.2, 19.9)
          ..moveTo(12, 8.7)
          ..lineTo(12, 19.9)
          ..moveTo(12, 11.9)
          ..lineTo(8.8, 15.6);
      case AppIcon.rukoo:
        circles.add((const Offset(18.4, 12.4), 1.9, true));
        path
          ..moveTo(3.8, 19.9)
          ..lineTo(20.2, 19.9)
          ..moveTo(10.4, 19.9)
          ..lineTo(10.4, 12.6)
          ..lineTo(16.4, 12.6)
          ..moveTo(10.4, 12.6)
          ..lineTo(13.2, 16.8);
      case AppIcon.standing:
        circles.add((const Offset(12, 6.6), 2.0, true));
        path
          ..moveTo(3.8, 19.9)
          ..lineTo(20.2, 19.9)
          ..moveTo(12, 8.7)
          ..lineTo(12, 19.9)
          ..moveTo(12, 11.9)
          ..lineTo(8.8, 15.6);
      case AppIcon.beads:
        for (var i = 0; i < 7; i++) {
          final a = math.pi * 0.86 + i * math.pi * 0.28;
          circles.add((
            Offset(12 + 6.3 * math.cos(a), 10.6 + 6.3 * math.sin(a)),
            1.1,
            false,
          ));
        }
        path
          ..moveTo(12, 17.2)
          ..lineTo(12, 20.6);
      case AppIcon.heart:
        path
          ..moveTo(12, 19.6)
          ..cubicTo(12, 19.6, 4.6, 15.2, 4.6, 10.3)
          ..arcToPoint(const Offset(12, 8.5),
              radius: const Radius.circular(3.9))
          ..arcToPoint(const Offset(19.4, 10.3),
              radius: const Radius.circular(3.9))
          ..cubicTo(19.4, 15.2, 12, 19.6, 12, 19.6)
          ..close();
      case AppIcon.grave:
        path
          ..moveTo(4.4, 19.9)
          ..lineTo(19.6, 19.9)
          ..moveTo(8.4, 19.9)
          ..lineTo(8.4, 10.6)
          ..arcToPoint(const Offset(15.6, 10.6),
              radius: const Radius.circular(3.6))
          ..lineTo(15.6, 19.9)
          ..moveTo(12, 9.4)
          ..lineTo(12, 13.4);
      case AppIcon.cloud:
        path
          ..moveTo(7.4, 17.4)
          ..arcToPoint(const Offset(7.8, 10.2),
              radius: const Radius.circular(3.5))
          ..arcToPoint(const Offset(16.4, 9.1),
              radius: const Radius.circular(4.4))
          ..arcToPoint(const Offset(17.2, 17.4),
              radius: const Radius.circular(3.3))
          ..close();
      case AppIcon.food:
        path
          ..moveTo(4.6, 12.4)
          ..lineTo(19.4, 12.4)
          ..arcToPoint(const Offset(4.6, 12.4),
              radius: const Radius.circular(7.4))
          ..close()
          ..moveTo(9.4, 9.8)
          ..cubicTo(9.4, 8.6, 10.4, 8.2, 10, 6.8)
          ..moveTo(13.4, 9.8)
          ..cubicTo(13.4, 8.6, 14.4, 8.2, 14, 6.8);
      case AppIcon.kaaba:
        path
          ..moveTo(7, 19.8)
          ..lineTo(7, 7.4)
          ..lineTo(12, 4.8)
          ..lineTo(17, 7.4)
          ..lineTo(17, 19.8)
          ..close()
          ..moveTo(7, 10.8)
          ..lineTo(17, 10.8);
      case AppIcon.travel:
        path
          ..moveTo(4.6, 11.4)
          ..lineTo(19.4, 4.6)
          ..lineTo(14.6, 19.4)
          ..lineTo(11.4, 13.4)
          ..close()
          ..moveTo(11.4, 13.4)
          ..lineTo(19.4, 4.6);
      case AppIcon.market:
        path
          ..moveTo(4.6, 10)
          ..lineTo(19.4, 10)
          ..lineTo(18.2, 6.2)
          ..lineTo(5.8, 6.2)
          ..close()
          ..moveTo(6.4, 10)
          ..lineTo(6.4, 19.6)
          ..moveTo(17.6, 10)
          ..lineTo(17.6, 19.6)
          ..moveTo(4.4, 19.6)
          ..lineTo(19.6, 19.6);
      case AppIcon.ring:
        circles.add((const Offset(9.6, 13.8), 4.2, false));
        circles.add((const Offset(14.4, 13.8), 4.2, false));
      case AppIcon.flame:
        path
          ..moveTo(12, 3.4)
          ..cubicTo(13.2, 6.6, 17.6, 9.4, 17.6, 13.8)
          ..arcToPoint(const Offset(6.4, 13.8),
              radius: const Radius.circular(5.6))
          ..cubicTo(6.4, 10.4, 9.2, 8.6, 12, 3.4)
          ..close()
          ..moveTo(12, 17.4)
          ..arcToPoint(const Offset(12, 12.6),
              radius: const Radius.circular(2.4), clockwise: false);
      case AppIcon.back:
        path
          ..moveTo(15.2, 4.8)
          ..lineTo(8.6, 12)
          ..lineTo(15.2, 19.2);
      case AppIcon.next:
        path
          ..moveTo(8.8, 4.8)
          ..lineTo(15.4, 12)
          ..lineTo(8.8, 19.2);
      case AppIcon.play:
        path
          ..moveTo(8.4, 5.4)
          ..lineTo(18.6, 12)
          ..lineTo(8.4, 18.6)
          ..close();
      case AppIcon.share:
        circles.add((const Offset(17.6, 5.6), 2.6, true));
        circles.add((const Offset(5.6, 12), 2.6, true));
        circles.add((const Offset(17.6, 18.4), 2.6, true));
        path
          ..moveTo(8.2, 10.8)
          ..lineTo(15.2, 6.8)
          ..moveTo(8.2, 13.2)
          ..lineTo(15.2, 17.2);
      case AppIcon.mushafOpen:
        // An open mushaf: two pages meeting at the spine, so it cannot be read
        // as the closed book the tile uses.
        path
          ..moveTo(12, 8.2)
          ..cubicTo(9.6, 6.4, 6.6, 6.2, 3.6, 6.6)
          ..lineTo(3.6, 17.8)
          ..cubicTo(6.6, 17.4, 9.6, 17.6, 12, 19.4)
          ..cubicTo(14.4, 17.6, 17.4, 17.4, 20.4, 17.8)
          ..lineTo(20.4, 6.6)
          ..cubicTo(17.4, 6.2, 14.4, 6.4, 12, 8.2)
          ..moveTo(12, 8.2)
          ..lineTo(12, 19.4)
          ..moveTo(5.6, 9.6)
          ..lineTo(9.6, 9.9)
          ..moveTo(5.6, 12.4)
          ..lineTo(9.6, 12.7)
          ..moveTo(18.4, 9.6)
          ..lineTo(14.4, 9.9)
          ..moveTo(18.4, 12.4)
          ..lineTo(14.4, 12.7);
      case AppIcon.stop:
        path
          ..moveTo(6.4, 6.4)
          ..lineTo(17.6, 17.6)
          ..moveTo(17.6, 6.4)
          ..lineTo(6.4, 17.6);
      case AppIcon.mic:
        path
          ..moveTo(12, 3.4)
          ..cubicTo(10.4, 3.4, 9.2, 4.7, 9.2, 6.3)
          ..lineTo(9.2, 12.2)
          ..cubicTo(9.2, 13.8, 10.4, 15.1, 12, 15.1)
          ..cubicTo(13.6, 15.1, 14.8, 13.8, 14.8, 12.2)
          ..lineTo(14.8, 6.3)
          ..cubicTo(14.8, 4.7, 13.6, 3.4, 12, 3.4)
          ..moveTo(6.4, 11.6)
          ..cubicTo(6.4, 15.1, 8.9, 17.6, 12, 17.6)
          ..cubicTo(15.1, 17.6, 17.6, 15.1, 17.6, 11.6)
          ..moveTo(12, 17.8)
          ..lineTo(12, 20.6);
      case AppIcon.more:
        circles.add((const Offset(6.4, 12), 1.5, true));
        circles.add((const Offset(12, 12), 1.5, true));
        circles.add((const Offset(17.6, 12), 1.5, true));
      case AppIcon.calendar:
        // A date, not an ornament: a sheet with two hanging tabs and a header.
        path
          ..moveTo(4.6, 6.2)
          ..lineTo(19.4, 6.2)
          ..lineTo(19.4, 20)
          ..lineTo(4.6, 20)
          ..close()
          ..moveTo(4.6, 9.6)
          ..lineTo(19.4, 9.6)
          ..moveTo(8.6, 3.6)
          ..lineTo(8.6, 7.2)
          ..moveTo(15.4, 3.6)
          ..lineTo(15.4, 7.2);
      case AppIcon.star:
        // No star anywhere in the app: this mark was a four-point sparkle and
        // is now a small ring with a dot, which reads as a marker rather than
        // a star. Every place that asked for it gets the ring.
        path
          ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 6.4))
          ..moveTo(12, 12)
          ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 1.6));
      case AppIcon.bookmark:
        // A ribbon mark, the same weight as the rest of the set.
        path
          ..moveTo(6.8, 3.8)
          ..lineTo(17.2, 3.8)
          ..lineTo(17.2, 20.2)
          ..lineTo(12, 15.8)
          ..lineTo(6.8, 20.2)
          ..close();
      case AppIcon.flag:
        path
          ..moveTo(6.4, 20.4)
          ..lineTo(6.4, 3.8)
          ..moveTo(6.4, 4.4)
          ..lineTo(17.6, 4.4)
          ..lineTo(15.4, 8.4)
          ..lineTo(17.6, 12.4)
          ..lineTo(6.4, 12.4);
      case AppIcon.search:
        circles.add((const Offset(10.6, 10.6), 6.2, false));
        path
          ..moveTo(15.2, 15.2)
          ..lineTo(20.2, 20.2);
      case AppIcon.indexList:
        // The surah index: three ruled lines with their marks, not a magnifier.
        circles.add((const Offset(5.6, 7.2), 1.1, true));
        circles.add((const Offset(5.6, 12), 1.1, true));
        circles.add((const Offset(5.6, 16.8), 1.1, true));
        path
          ..moveTo(9.2, 7.2)
          ..lineTo(19.2, 7.2)
          ..moveTo(9.2, 12)
          ..lineTo(19.2, 12)
          ..moveTo(9.2, 16.8)
          ..lineTo(16.4, 16.8);
      case AppIcon.gear:
        circles.add((const Offset(12, 12), 3.2, false));
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          path
            ..moveTo(12 + math.cos(a) * 6.2, 12 + math.sin(a) * 6.2)
            ..lineTo(12 + math.cos(a) * 8.6, 12 + math.sin(a) * 8.6);
        }
        circles.add((const Offset(12, 12), 6.2, false));
      case AppIcon.plus:
        path
          ..moveTo(12, 5.4)
          ..lineTo(12, 18.6)
          ..moveTo(5.4, 12)
          ..lineTo(18.6, 12);
      case AppIcon.headphones:
        // A headband over two ear cups, drawn as an arc so it reads as a pair
        // of headphones rather than a circle.
        path
          ..moveTo(5.2, 15.4)
          ..quadraticBezierTo(5.2, 5.6, 12, 5.6)
          ..quadraticBezierTo(18.8, 5.6, 18.8, 15.4);
        path
          ..addRRect(RRect.fromRectAndRadius(
              const Rect.fromLTWH(3.6, 13.4, 3.6, 6.2),
              const Radius.circular(1.6)))
          ..addRRect(RRect.fromRectAndRadius(
              const Rect.fromLTWH(16.8, 13.4, 3.6, 6.2),
              const Radius.circular(1.6)));
      case AppIcon.textSize:
        // A large A beside a smaller one: the usual "text size" mark. Two T's
        // read as the letters I and T instead, which is why it is not that.
        path
          ..moveTo(3.8, 18.2)
          ..lineTo(7.6, 5.8)
          ..lineTo(11.4, 18.2)
          ..moveTo(5.2, 14.2)
          ..lineTo(10.0, 14.2)
          ..moveTo(13.8, 18.2)
          ..lineTo(16.4, 10.4)
          ..lineTo(19.0, 18.2)
          ..moveTo(14.8, 15.2)
          ..lineTo(18.0, 15.2);
      case AppIcon.pin:
        // A place mark: a teardrop with a hole in it. It has to survive 18dp,
        // where the mosque door's dome and minarets close into one bar.
        path
          ..moveTo(12, 20.8)
          ..cubicTo(9.6, 17.6, 5.6, 13.9, 5.6, 10.0)
          ..arcToPoint(const Offset(18.4, 10.0),
              radius: const Radius.circular(6.4))
          ..cubicTo(18.4, 13.9, 14.4, 17.6, 12, 20.8)
          ..close();
        circles.add((const Offset(12, 10.0), 2.4, false));
      case AppIcon.reset:
        // A circular arrow: an almost-closed ring with an arrowhead, so a
        // counter reset reads as the same family as everything else.
        // A closed ring reads as a plain circle at 22px, so the ring is left
        // open at the top with the arrowhead sitting in the gap.
        path
          ..moveTo(18.9, 12.0)
          ..arcToPoint(const Offset(5.1, 12.0),
              radius: const Radius.circular(6.9),
              largeArc: true,
              clockwise: false)
          ..moveTo(2.8, 9.6)
          ..lineTo(5.1, 12.2)
          ..lineTo(7.9, 9.6);
      case AppIcon.download:
        // An arrow into a tray: the same weight as the rest of the set, and
        // the tray is a single open line rather than a filled bar.
        path
          ..moveTo(12, 4.6)
          ..lineTo(12, 14.2)
          ..moveTo(8.2, 10.6)
          ..lineTo(12, 14.4)
          ..lineTo(15.8, 10.6)
          ..moveTo(4.8, 17.2)
          ..lineTo(4.8, 19.2)
          ..lineTo(19.2, 19.2)
          ..lineTo(19.2, 17.2);
      case AppIcon.check:
        path
          ..moveTo(5.4, 12.6)
          ..lineTo(9.8, 17)
          ..lineTo(18.6, 7.4);
      case AppIcon.pause:
        // Two bars, the same weight as the strokes around it. A stop sign here
        // read as a cross, which looks like "close" rather than "pause".
        path
          ..moveTo(9.2, 5.6)
          ..lineTo(9.2, 18.4)
          ..moveTo(14.8, 5.6)
          ..lineTo(14.8, 18.4);
      case AppIcon.trash:
        path
          ..moveTo(5.2, 7.4)
          ..lineTo(18.8, 7.4)
          ..moveTo(9.6, 7.4)
          ..lineTo(9.6, 4.9)
          ..lineTo(14.4, 4.9)
          ..lineTo(14.4, 7.4)
          ..moveTo(7.2, 7.4)
          ..lineTo(8.2, 19.4)
          ..lineTo(15.8, 19.4)
          ..lineTo(16.8, 7.4);
      case AppIcon.chevron:
        // Points left: the Arabic layout reads right to left, so "forward"
        // at the trailing edge of a row points left.
        path
          ..moveTo(14.6, 5.6)
          ..lineTo(8.6, 12)
          ..lineTo(14.6, 18.4);
    }

    if (filled) canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
    for (final (center, radius, isFilled) in circles) {
      if (isFilled) {
        canvas.drawCircle(center, radius, fill);
      } else {
        canvas.drawCircle(center, radius, stroke);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AppIconPainter old) =>
      old.icon != icon ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.filled != filled;
}

/// Every adhkar category gets its own mark instead of one shared sparkle.
AppIcon iconForAdhkarTitle(String title) {
  final t = title;
  bool has(List<String> keys) => keys.any(t.contains);
  if (has(['الاستيقاظ'])) return AppIcon.sunrise;
  if (has(['الصباح'])) return AppIcon.sun;
  if (has(['المساء'])) return AppIcon.moon;
  if (has(['النوم', 'تقلب ليلا', 'الفزع', 'الرؤيا', 'الحلم'])) {
    return AppIcon.sleep;
  }
  // Adjacent moments get their own mark: entering and leaving, bowing,
  // prostrating, and rising from the bow are four different acts.
  if (has(['الخروج من الخلاء', 'بعد الفراغ من الوضوء']))
    return AppIcon.waterOut;
  if (has(['دخول الخلاء', 'قبل الوضوء'])) return AppIcon.waterIn;
  if (has(['الخروج من المنزل'])) return AppIcon.houseOut;
  if (has(['دخول المنزل'])) return AppIcon.houseIn;
  if (has(['الرفع من الركوع'])) return AppIcon.standing;
  if (has(['الركوع'])) return AppIcon.rukoo;
  if (has(['السجود', 'التشهد', 'السلام من الصلاة'])) return AppIcon.sujud;
  if (has(['المسجد', 'الآذان'])) return AppIcon.mosqueDoor;
  if (has(['الثوب', 'وضع ثوبه'])) return AppIcon.cloth;
  if (has(['الاستفتاح', 'الاستخارة', 'قنوت', 'الصلاة على النبي'])) {
    return AppIcon.prayer;
  }
  if (has(['المريض', 'عيادة', 'وجعا', 'العين'])) return AppIcon.heart;
  if (has(['الميت', 'القبر', 'المحتضر', 'التعزية', 'مصيبة', 'الفرط'])) {
    return AppIcon.grave;
  }
  if (has(['الهلال'])) return AppIcon.moon;
  if (has(['المطر', 'الريح', 'الرعد', 'الاستسقاء', 'الاستصحاء'])) {
    return AppIcon.cloud;
  }
  if (has(['الطعام', 'إفطار', 'الصائم', 'الضيف', 'الثمر'])) return AppIcon.food;
  if (has(['السفر', 'الركوب', 'المركوب', 'القرية', 'السوق', 'الرجوع'])) {
    return AppIcon.travel;
  }
  if (has(['الحج', 'العمرة', 'الصفا', 'عرفة', 'الجمار', 'الركن', 'المشعر'])) {
    return AppIcon.kaaba;
  }
  if (has(['المتزوج', 'الزوجة'])) return AppIcon.ring;
  if (has(['الغضب', 'الهم', 'الحزن', 'الكرب', 'الخوف'])) return AppIcon.flame;
  if (has(['التسبيح', 'الاستغفار', 'التحميد', 'التهليل', 'التكبير'])) {
    return AppIcon.beads;
  }
  return AppIcon.star;
}
