import 'dart:ui';

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// A frosted surface: what is behind the card shows through it, blurred, so the
/// card reads as glass on the page rather than as another flat panel. In the
/// light theme it stays the cream card; in the dark theme it is a translucent
/// wash over the deep ground.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding = EdgeInsets.zero,
    this.blur = 18,
    this.tint,
    this.border,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double blur;
  final Color? tint;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: tint ??
                (AppColors.isDark
                    ? const Color(0x1AF7F4EC)
                    : AppColors.cardDark.withOpacity(0.92)),
            borderRadius: shape,
            border: Border.all(
              color: border ??
                  (AppColors.isDark
                      ? const Color(0x24F7F4EC)
                      : AppColors.sand),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
