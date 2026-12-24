import 'package:flutter/material.dart';

import '../seasonal/season.dart';

/// Sanctuary Editorial palette: a warm paper ground, olive as the working
/// colour, gold kept for accents and rules only, and ink for text.
///
/// The same tokens carry a second set of values for the dark theme, so every
/// screen moves at once instead of each one guessing. [setDark] is called by the
/// app root when the theme changes; widgets read the tokens as they always did.
class AppColors {
  AppColors._();

  static bool _dark = false;
  static bool get isDark => _dark;
  static void setDark(bool value) => _dark = value;

  /// The season currently being worn, if any. A season repaints a handful of
  /// tokens and leaves the rest alone: it is a coat of paint over the same
  /// palette, never a second theme. Only the light palette moves, because the
  /// dark ground is near-black and a seasonal paper there would fight the
  /// contrast the dark theme exists to provide.
  static SeasonPalette? _season;
  static SeasonPalette? get season => _season;
  static void setSeason(SeasonPalette? value) => _season = value;

  static Color _pick(int light, int dark) =>
      Color(_dark ? dark : light);

  // Olive family
  static Color get deepEmerald =>
      (!_dark && _season != null) ? _season!.accent : _pick(0xFF415A36, 0xFF7B9A5E);
  static Color get deepEmeraldDark => (!_dark && _season != null)
      ? _season!.accentDark
      : _pick(0xFF33472B, 0xFF3E5533);
  static Color get mutedGreen => _pick(0xFF899A5A, 0xFFA7B98A);
  static Color get softEmerald => _pick(0xFFB8BFA0, 0xFF4A5A3E);

  // Paper: in the dark theme these are the deep ground and the cards on it.
  static Color get warmIvory => (!_dark && _season != null)
      ? _season!.paperMid
      : _pick(0xFFF8FAF0, 0xFF0E120F);
  static Color get warmIvoryDark => (!_dark && _season != null)
      ? _season!.paperBottom
      : _pick(0xFFEFEDE2, 0xFF151B16);
  static Color get parchment => (!_dark && _season != null)
      ? _season!.paperTop
      : _pick(0xFFFBF9F1, 0xFF121814);
  static Color get surfaceDark => _pick(0xFFF8FAF0, 0xFF0E120F);
  static Color get cardDark => _pick(0xFFFFFDF6, 0xFF1A211A);

  /// The translucent card fill: in the dark theme a pale cream at low alpha over
  /// the deep ground, which is what makes the cards read as glass.
  static Color get glassFill => _pick(0xFFFCF8EE, 0x14F7F4EC);
  static Color get glassBorder => _pick(0x00FFFFFF, 0x26F7F4EC);

  /// The lift under a card: the references have no borders, so depth comes
  /// from a shadow instead. Light mode gets a warm soft one; the dark ground
  /// needs a deeper shadow to separate a card from near-black.
  static List<BoxShadow> get cardShadow => _dark
      ? const [
          BoxShadow(
              color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 8)),
        ]
      : const [
          BoxShadow(
              color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 8)),
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 3, offset: Offset(0, 1)),
        ];

  /// Cream ink: what sits on olive fills. The dark theme's page ground is
  /// near-black, so text on a fill cannot borrow the ground token.
  static Color get cream => _pick(0xFFF8FAF0, 0xFFEFEBE0);

  /// The disc behind a number, such as a surah index. Light puts a cream disc
  /// under olive ink; the dark ground cannot take cream at full strength, so
  /// the disc drops to a faint wash and the ink moves to gold.
  static Color get badgeFill => _pick(0xFFF8FAF0, 0x1FF7F4EC);
  static Color get badgeInk => _pick(0xFF415A36, 0xFFD9B569);
  static Color get badgeBorder => _pick(0x00000000, 0x26D9B569);

  // Gold: the pale swatch is a wash, the deep one is for ink-level contrast.
  static Color get mutedGold =>
      (!_dark && _season != null) ? _season!.gold : _pick(0xFFA8842C, 0xFFD9B569);
  static Color get mutedGoldLight => (!_dark && _season != null)
      ? _season!.goldLight
      : _pick(0xFFC39A3E, 0xFFE7C77E);
  static Color get goldPale => _pick(0xFFF4EFB1, 0xFFF4EFB1);
  static Color get goldGlow => _pick(0x33A8842C, 0x33D9B569);

  // Sand
  static Color get sand =>
      (!_dark && _season != null) ? _season!.sand : _pick(0xFFD9D1BD, 0xFF2E382C);
  static Color get bergamot => _pick(0xFF3F2A2D, 0xFFD9C7BE);

  // Ink
  static Color get textPrimary => _pick(0xFF23261E, 0xFFEFEBE0);
  static Color get textSecondary => _pick(0xFF5E6455, 0xFFB6BDA9);
  static Color get textOnEmerald => _pick(0xFFF8FAF0, 0xFF10160F);
  static Color get textMuted => _pick(0xFF8A8D7C, 0xFF8B927F);
  static Color get textOnDark => _pick(0xFF23261E, 0xFFEFEBE0);

  /// The translucent fill frosted cards sit on. Light keeps the old wash; dark
  /// uses a pale cream at low alpha so a blur behind it reads as glass.
  static Color get glass => _pick(0x99FFFFFF, 0x1AF7F4EC);

  // Semantic
  static Color get success => _pick(0xFF415A36, 0xFF8FAE72);
  static Color get warning => _pick(0xFFA8842C, 0xFFD9B569);
  static Color get error => _pick(0xFF9C3B2E, 0xFFE08672);
  static Color get info => _pick(0xFF4A6B7B, 0xFF8FB3C4);

  // Borders & dividers
  static Color get borderLight => _pick(0x00FFFFFF, 0x33D9B569);
  static Color get borderDark => _pick(0x33D9D1BD, 0x1AF7F4EC);
  static Color get divider => _pick(0x1A23261E, 0x1AF7F4EC);

  // Prayer / adhkar
  static Color get prayerActive => deepEmerald;
  static Color get adhkarProgress => mutedGold;
  static Color get ayahHighlight => _pick(0x14A8842C, 0x1FD9B569);
}
