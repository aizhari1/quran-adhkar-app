import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_icons.dart';
import 'app_typography.dart';

/// المحراب: the proposed identity, as tokens rather than as a mood.
///
/// Three grounds with a job each, three radii, two faces with one scale, and
/// four recurring details — the rule under a title, the medallion around a
/// number, the 12/16 rhythm, and the double frame on the screens that are a
/// niche. Everything here is a constant so a screen cannot invent its own.
class Mihrab {
  Mihrab._();

  // Grounds. Paper for reading, ink for index and assembly, night for the
  // player and the mushaf chrome.
  static const Color paper = Color(0xFFF6F0E2);
  static const Color paperRule = Color(0xFFD9CFB4);
  static const Color ink = Color(0xFF17251E);
  static const Color inkLift = Color(0xFF1F3128);
  static const Color night = Color(0xFF101A15);
  static const Color gold = Color(0xFFE4BF71);
  static const Color goldDim = Color(0xFFB99A57);
  static const Color cream = Color(0xFFF3EEE1);
  static const Color mist = Color(0xFFA9B7A2);

  // Three radii. 4 for chips and marks, 10 for cards, 0 for bands and rules.
  static const double rMark = 4;
  static const double rCard = 10;

  // One scale, with its line heights.
  static const TextStyle display = TextStyle(
      fontFamily: AppTypography.classicArabic,
      fontSize: 28,
      height: 1.35,
      color: cream);
  static const TextStyle title = TextStyle(
      fontFamily: AppTypography.classicArabic,
      fontSize: 22,
      height: 1.4,
      color: cream);
  static const TextStyle heading = TextStyle(
      fontFamily: AppTypography.arabicUiFontFamily,
      fontSize: 17,
      height: 1.5,
      fontWeight: FontWeight.w600,
      color: cream);
  static const TextStyle body = TextStyle(
      fontFamily: AppTypography.arabicUiFontFamily,
      fontSize: 14,
      height: 1.75,
      color: cream);
  static const TextStyle label = TextStyle(
      fontFamily: AppTypography.arabicUiFontFamily,
      fontSize: 11.5,
      height: 1.5,
      color: mist);
  static const TextStyle micro = TextStyle(
      fontFamily: AppTypography.arabicUiFontFamily,
      fontSize: 10,
      height: 1.4,
      color: mist);

  // The rhythm.
  static const double gap = 12;
  static const double gapLarge = 16;
}

/// The rule under a title: 1px of gold, and it stops where the title stops
/// rather than running the width of the screen.
class TitleRule extends StatelessWidget {
  const TitleRule({super.key, required this.title, this.subtitle, this.onInk = true});

  final String title;
  final String? subtitle;
  final bool onInk;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title,
              style: Mihrab.title.copyWith(
                  color: onInk ? Mihrab.cream : Mihrab.ink)),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(width: 34, height: 1, color: Mihrab.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                    height: 1,
                    color: (onInk ? Mihrab.gold : Mihrab.goldDim)
                        .withOpacity(0.25)),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, style: Mihrab.micro),
          ],
        ],
      );
}

/// A number inside a thin ring, set in the display face: the one place a
/// number is an identity rather than a value.
class Medallion extends StatelessWidget {
  const Medallion({super.key, required this.text, this.size = 34, this.color = Mihrab.gold});

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color.withOpacity(0.55), width: 1),
        ),
        child: Text(text,
            style: TextStyle(
                fontFamily: AppTypography.classicArabic,
                fontSize: size * 0.46,
                height: 1.0,
                color: color)),
      );
}

/// A row in an index screen: medallion, title, one line under it, hairline
/// below. No card, no radius, no border box.
class IndexRow extends StatelessWidget {
  const IndexRow({
    super.key,
    required this.medallion,
    required this.title,
    required this.note,
    this.trailing,
    this.last = false,
  });

  final String medallion;
  final String title;
  final String note;
  final Widget? trailing;
  final bool last;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                Medallion(text: medallion, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: Mihrab.heading),
                      const SizedBox(height: 2),
                      Text(note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Mihrab.micro),
                    ],
                  ),
                ),
                trailing ??
                    AppIconView(AppIcon.chevron,
                        size: 15, color: Mihrab.gold.withOpacity(0.8)),
              ],
            ),
          ),
          if (!last)
            Container(height: 1, color: Mihrab.gold.withOpacity(0.16)),
        ],
      );
}

/// The niche: a double rule inset from the edge, for the two screens that are
/// a framed thing rather than a page — the printed mushaf and the player.
class Niche extends StatelessWidget {
  const Niche({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          border: Border.all(color: Mihrab.gold.withOpacity(0.55), width: 1),
          borderRadius: BorderRadius.circular(Mihrab.rCard),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Mihrab.gold.withOpacity(0.22), width: 1),
            borderRadius: BorderRadius.circular(Mihrab.rMark),
          ),
          child: child,
        ),
      );
}
