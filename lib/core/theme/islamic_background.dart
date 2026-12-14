import 'dart:math';
import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Warm paper with a faint olive eight-pointed star lattice.
class IslamicBackground extends StatelessWidget {
  const IslamicBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: AppColors.isDark
                ? const [
                    Color(0xFF0B0F0C),
                    Color(0xFF0E120F),
                    Color(0xFF131A12),
                  ]
                : AppColors.season != null
                    ? [
                        AppColors.season!.paperTop,
                        AppColors.season!.paperMid,
                        AppColors.season!.paperBottom,
                      ]
                    : const [
                        Color(0xFFFBF9F1),
                        Color(0xFFF8FAF0),
                        Color(0xFFEFEDE2),
                      ],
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
      ..color = AppColors.isDark
          ? const Color(0x1AD9B569)
          : (AppColors.season?.motif ?? const Color(0x14415A36));
    for (var x = 0.0; x < size.width + 90; x += 90) {
      for (var y = 0.0; y < size.height + 90; y += 90) {
        final path = Path();
        for (var i = 0; i < 16; i++) {
          final r = i.isEven ? 36.0 : 25.0;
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
