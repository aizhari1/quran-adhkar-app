import 'package:flutter/material.dart';

import 'app_icons.dart';
import 'app_typography.dart';

/// The expressive kit: his palette as Material 3 roles, and the four shapes the
/// references are built from — a floating dock, a coloured icon tile, a
/// borderless card that lifts off the ground on a soft shadow, and a drawn arch
/// at the head of a screen where a photograph would sit.
///
/// Its own file on purpose: lib/core/theme/mihrab.dart belongs to the arch
/// screens and is not rewritten from here.
class Ex {
  Ex._();

  static const Color ground = Color(0xFFF6EFE1);
  static const Color groundLift = Color(0xFFFCF8EE);
  static const Color ink = Color(0xFF1B2A20);
  static const Color green = Color(0xFF3E5A3A);
  static const Color greenDeep = Color(0xFF22351F);
  static const Color gold = Color(0xFFB8913F);
  static const Color goldLight = Color(0xFFE7C87E);
  static const Color clay = Color(0xFFB5643C);
  static const Color mist = Color(0xFF6E7A63);

  static const double rCard = 22;
  static const double rTile = 14;
  static const double rDock = 30;

  /// Room a scrolling screen must leave under its last item: the dock's own
  /// height, its margin, and the reach of its shadow. Every screen that carries
  /// the dock pads its list by this, so nothing is cut through its text.
  static const double dockInset = 62 + 12 + 24 + 12;

  static ThemeData theme() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: green,
      onPrimary: Color(0xFFF7F3E6),
      primaryContainer: Color(0xFFDDE6D4),
      onPrimaryContainer: Color(0xFF16200F),
      secondary: gold,
      onSecondary: Color(0xFF2A1F06),
      secondaryContainer: Color(0xFFF3E4BF),
      onSecondaryContainer: Color(0xFF3B2C08),
      tertiary: clay,
      onTertiary: Color(0xFFFDF1E8),
      tertiaryContainer: Color(0xFFF6DFD2),
      onTertiaryContainer: Color(0xFF3A1B0C),
      error: Color(0xFF8C2F2F),
      onError: Color(0xFFF7F3E6),
      surface: ground,
      onSurface: ink,
      surfaceContainerLowest: Color(0xFFFDFAF2),
      surfaceContainerLow: groundLift,
      surfaceContainer: Color(0xFFF1E8D6),
      surfaceContainerHigh: Color(0xFFEAE0CC),
      surfaceContainerHighest: Color(0xFFE2D7C1),
      onSurfaceVariant: mist,
      outline: Color(0xFF9AA38C),
      outlineVariant: Color(0xFFD5CBB4),
      shadow: Color(0x33000000),
      scrim: Color(0x66000000),
      inverseSurface: Color(0xFF2A382C),
      onInverseSurface: Color(0xFFF3EFE2),
      inversePrimary: Color(0xFFB4CCA4),
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: ground,
      textTheme: base.textTheme.copyWith(
        displayMedium: const TextStyle(
            fontFamily: AppTypography.classicArabic,
            fontSize: 34,
            height: 1.15,
            fontWeight: FontWeight.w700,
            color: ink),
        titleLarge: const TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: 17,
            height: 1.5,
            fontWeight: FontWeight.w700,
            color: ink),
        titleMedium: const TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: 14.5,
            height: 1.5,
            fontWeight: FontWeight.w600,
            color: ink),
        bodyMedium: const TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: 13,
            height: 1.7,
            color: ink),
        bodySmall: const TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: 11.5,
            height: 1.5,
            color: mist),
        labelSmall: const TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: 10.5,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: mist),
      ),
    );
  }
}

/// The dock floats over the screen rather than sitting beside it, so the list
/// underneath scrolls behind it and keeps [Ex.dockInset] of room at the end.
class DockScaffold extends StatelessWidget {
  const DockScaffold({super.key, required this.child, required this.dock});

  final Widget child;
  final Widget dock;

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          Positioned.fill(child: child),
          Positioned(left: 0, right: 0, bottom: 0, child: dock),
        ],
      );
}

/// A small rounded tile that carries a colour of its own — the references put
/// one on every row and every category, and it is where the palette lives.
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    required this.color,
    this.size = 38,
    this.onDark = false,
  });

  final AppIcon icon;
  final Color color;
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withOpacity(onDark ? 0.9 : 0.16),
          borderRadius: BorderRadius.circular(size * 0.34),
        ),
        child: AppIconView(icon,
            size: size * 0.46,
            color: onDark ? Ex.groundLift : color,
            strokeWidth: 1.6),
      );
}

/// A card with no border: it lifts off the ground on a soft shadow and a
/// slightly warmer surface, which is how the references make depth.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = Ex.groundLift,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(Ex.rCard),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 8)),
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 3, offset: Offset(0, 1)),
          ],
        ),
        child: child,
      );
}

/// A number in a square, set big in the display face: the references count
/// things in tiles rather than in sentences.
class NumberTile extends StatelessWidget {
  const NumberTile({
    super.key,
    required this.number,
    required this.label,
    this.tint = Ex.groundLift,
    this.onTint = Ex.ink,
  });

  final String number;
  final String label;
  final Color tint;
  final Color onTint;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(Ex.rCard),
          boxShadow: tint == Ex.groundLift
              ? const [
                  BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 14,
                      offset: Offset(0, 6))
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(number,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                      fontFamily: AppTypography.classicArabic,
                      fontSize: 30,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                      color: onTint)),
            ),
            const SizedBox(height: 4),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 10.5,
                    color: onTint.withOpacity(0.75))),
          ],
        ),
      );
}

/// The floating dock: inset from the edges, rounded, shadowed, one item in a
/// filled pill and one raised round action in the middle — the shape every
/// reference uses in place of a full-width bar.
class Dock extends StatelessWidget {
  const Dock({super.key, required this.active, this.onDark = false});

  /// Index into home / mushaf / search / sections, or -1 for none.
  final int active;
  final bool onDark;

  /// The shipped bar's destinations, unchanged: same six, same order, same
  /// labels, same routes. The restyle changes how they look, not what is there.
  /// Search is an action and stays in the header of the screens that have
  /// something to search.
  static const _items = [
    (AppIcon.home, 'الرئيسية'),
    (AppIcon.prayer, 'الصلاة'),
    (AppIcon.quran, 'المصحف'),
    (AppIcon.adhkar, 'الأذكار'),
    (AppIcon.headphones, 'الصوتيات'),
    (AppIcon.sections, 'الأقسام'),
  ];

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: onDark ? Ex.greenDeep : Ex.groundLift,
          borderRadius: BorderRadius.circular(Ex.rDock),
          boxShadow: const [
            BoxShadow(
                color: Color(0x26000000), blurRadius: 24, offset: Offset(0, 12))
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: i == active
                        ? (onDark ? Ex.goldLight : Ex.green)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIconView(_items[i].$1,
                          size: 19.5,
                          color: i == active
                              ? (onDark ? Ex.greenDeep : Ex.groundLift)
                              : (onDark ? Ex.goldLight : Ex.mist),
                          strokeWidth: i == active ? 1.85 : 1.6),
                      const SizedBox(height: 3),
                      Text(
                        _items[i].$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 9.5,
                          height: 1.15,
                          fontWeight: i == active
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: i == active
                              ? (onDark ? Ex.greenDeep : Ex.groundLift)
                              : Ex.mist,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
}

/// A card with no border: it lifts off the ground on a soft shadow and a
/// slightly warmer surface, which is how the references make depth.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = Ex.groundLift,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(Ex.rCard),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 8)),
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 3, offset: Offset(0, 1)),
          ],
        ),
        child: child,
      );
}

/// A number in a square, set big in the display face: the references count
/// things in tiles rather than in sentences.
class NumberTile extends StatelessWidget {
  const NumberTile({
    super.key,
    required this.number,
    required this.label,
    this.tint = Ex.groundLift,
    this.onTint = Ex.ink,
  });

  final String number;
  final String label;
  final Color tint;
  final Color onTint;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(Ex.rCard),
          boxShadow: tint == Ex.groundLift
              ? const [
                  BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 14,
                      offset: Offset(0, 6))
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(number,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                      fontFamily: AppTypography.classicArabic,
                      fontSize: 30,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                      color: onTint)),
            ),
            const SizedBox(height: 4),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 10.5,
                    color: onTint.withOpacity(0.75))),
          ],
        ),
      );
}

/// The floating dock: inset from the edges, rounded, shadowed, one item in a
/// filled pill and one raised round action in the middle — the shape every
/// reference uses in place of a full-width bar.
class Dock extends StatelessWidget {
  const Dock({super.key, required this.active, this.onDark = false});

  /// Index into home / mushaf / search / sections, or -1 for none.
  final int active;
  final bool onDark;

  /// His five destinations, the ones he navigates to daily, in his order.
  /// Search is an action and lives in the header of the screens that have
  /// something to search; it does not take a slot here.
  static const _items = [
    (AppIcon.home, 'الرئيسية'),
    (AppIcon.prayer, 'الصلاة'),
    (AppIcon.quran, 'المصحف'),
    (AppIcon.adhkar, 'الأذكار'),
    (AppIcon.sections, 'الأقسام'),
  ];

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        padding: const EdgeInsets.fromLTRB(10, 9, 6, 9),
        decoration: BoxDecoration(
          color: onDark ? Ex.greenDeep : Ex.groundLift,
          borderRadius: BorderRadius.circular(Ex.rDock),
          boxShadow: const [
            BoxShadow(
                color: Color(0x26000000), blurRadius: 24, offset: Offset(0, 12))
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < _items.length; i++)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: i == active
                      ? (onDark ? Ex.goldLight : Ex.green)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: AppIconView(_items[i].$1,
                    size: 19,
                    color: i == active
                        ? (onDark ? Ex.greenDeep : Ex.groundLift)
                        : (onDark ? Ex.goldLight : Ex.mist),
                    strokeWidth: i == active ? 1.9 : 1.6),
              ),
            // The raised action rides on the dock's end, so it costs no
            // destination its place.
            _raised(),
          ],
        ),
      );

  Widget _raised() => Transform.translate(
        offset: const Offset(0, -14),
        child: Container(
          width: 54,
          height: 54,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Ex.gold,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 12,
                  offset: Offset(0, 3))
            ],
          ),
          child: AppIconView(AppIcon.play,
              size: 22, color: Ex.greenDeep, strokeWidth: 1.9, filled: true),
        ),
      );
}

/// The drawn arch at the head of a screen, where the references put a
/// photograph or an illustration: a pointed arch, a hanging lamp, and a soft
/// wash of colour behind them.
class ArchHead extends StatelessWidget {
  const ArchHead({super.key, required this.height, this.wash = Ex.green});

  final double height;
  final Color wash;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(Ex.rCard)),
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      wash.withOpacity(0.92),
                      wash.withOpacity(0.62),
                      Ex.ground,
                    ],
                    stops: const [0, 0.62, 1],
                  ),
                ),
              ),
              CustomPaint(painter: _ArchPainter()),
            ],
          ),
        ),
      );
}

class _ArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // A horizon of arches at the foot of the head: ornament where the
    // references put a photograph, and out of the way of the words above it.
    final wash = Paint()..color = Ex.groundLift.withOpacity(0.13);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Ex.goldLight.withOpacity(0.45);

    void arch(double cx, double width, double height) {
      final half = width / 2;
      final base = size.height;
      final top = base - height;
      final path = Path()
        ..moveTo(cx - half, base)
        ..lineTo(cx - half, top + height * 0.45)
        ..quadraticBezierTo(cx - half, top, cx, top)
        ..quadraticBezierTo(cx + half, top, cx + half, top + height * 0.45)
        ..lineTo(cx + half, base)
        ..close();
      canvas.drawPath(path, wash);
      canvas.drawPath(path, edge);
    }

    arch(size.width * 0.16, size.width * 0.30, size.height * 0.34);
    arch(size.width * 0.50, size.width * 0.36, size.height * 0.52);
    arch(size.width * 0.84, size.width * 0.30, size.height * 0.34);

    // A ring of light behind the middle arch, the way the references put a
    // glow under their hero numbers.
    canvas.drawCircle(
        Offset(size.width * 0.50, size.height * 0.52),
        size.width * 0.17,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Ex.goldLight.withOpacity(0.30));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
