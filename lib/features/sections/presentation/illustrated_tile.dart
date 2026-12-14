import 'package:flutter/material.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_colors.dart';

/// Native vector artwork, not a borrowed photo. The icon and caption remain
/// readable on the same surface in both app themes.
class IllustratedTile extends StatelessWidget {
  const IllustratedTile(
      {super.key,
      required this.title,
      required this.icon,
      required this.colors,
      required this.onTap,
      this.subtitle,
      this.hero = false});

  final String title;
  final String? subtitle;
  final AppIcon icon;
  final List<Color> colors;
  final VoidCallback onTap;
  final bool hero;

  /// A season pulls every tile towards its own accent, so the hub reads as one
  /// occasion rather than the usual colours with a different background. Each
  /// tile keeps its own light and shade; only the hue moves.
  List<Color> get _painted {
    final season = AppColors.season;
    if (season == null) return colors;
    return [
      Color.lerp(colors.first, season.accent, 0.55)!,
      Color.lerp(colors.last, season.accentDark, 0.65)!,
    ];
  }

  @override
  Widget build(BuildContext context) => Material(
        color: _painted.last,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _painted),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x55D6B47B)),
          ),
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: hero ? 172 : null,
              child: Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _PanelArt(hero))),
                if (hero)
                  PositionedDirectional(
                    top: 20,
                    end: 24,
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0x1FE7CB94),
                            border: Border.all(color: const Color(0x80E7CB94))),
                        child: SizedBox.square(
                            dimension: 70,
                            child: Center(
                                child: AppIconView(icon,
                                    size: 34,
                                    color: const Color(0xFFE7CB94))))),
                  ),
                Padding(
                  padding: EdgeInsets.all(hero ? 18 : 12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (!hero) ...[
                          AppIconView(icon,
                              size: 23, color: const Color(0xFFE7CB94)),
                          const Spacer()
                        ],
                        Text(title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: hero ? 26 : 16,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFFFF4DF),
                                height: 1.2)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 5),
                          Text(subtitle!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFFEADDC5),
                                  height: 1.4))
                        ],
                      ]),
                ),
              ]),
            ),
          ),
        ),
      );
}

class _PanelArt extends CustomPainter {
  const _PanelArt(this.hero);
  final bool hero;
  @override
  void paint(Canvas canvas, Size size) {
    // The tile is a colour and a gradient, nothing drawn on top of it. The
    // concentric rings and diamonds that used to sit here read as noise behind
    // the type, so they are gone: the gradient alone is what the text needs to
    // stay legible.
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Color(0x26040C0C), Color(0x8A040C0C)],
          ).createShader(Offset.zero & size));
  }

  @override
  bool shouldRepaint(_PanelArt oldDelegate) => oldDelegate.hero != hero;
}
