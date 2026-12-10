import 'dart:math';
import 'package:flutter/material.dart';

/// Dark emerald gradient with a faint eight-pointed star lattice.
class IslamicBackground extends StatelessWidget {
  const IslamicBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF14473A), Color(0xFF0A1F1A), Color(0xFF07131C)],
          ),
        ),
        child: CustomPaint(painter: _Stars(), child: child),
      );
}

class _Stars extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0x16C5A46D);
    for (var x = 0.0; x < size.width + 90; x += 90) {
      for (var y = 0.0; y < size.height + 90; y += 90) {
        final path = Path();
        for (var i = 0; i < 16; i++) {
          final r = i.isEven ? 34.0 : 26.0;
          final a = i * pi / 8;
          final p = Offset(x + r * cos(a), y + r * sin(a));
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path..close(), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Stars old) => false;
}
