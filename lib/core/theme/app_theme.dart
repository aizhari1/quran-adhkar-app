import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_typography.dart';
import 'expressive.dart';

class AppTheme {
  AppTheme._();

  /// Every screen wears the same head: the deep green field of the home page,
  /// rounded at its foot, with cream on it in both themes.
  static AppBarTheme _appBar() => const AppBarTheme(
        backgroundColor: Ex.greenDeep,
        surfaceTintColor: Colors.transparent,
        foregroundColor: _onHead,
        iconTheme: IconThemeData(color: _onHead),
        actionsIconTheme: IconThemeData(color: _onHead),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(26))),
        titleTextStyle: TextStyle(
            fontFamily: AppTypography.classicArabic,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            height: 1.4,
            color: _onHead),
      );

  static const Color _onHead = Color(0xFFF8FAF0);

  /// The tokens read [AppColors], which carries both sets of values, so each
  /// theme is built with the flag set for it.
  static ThemeData get light {
    AppColors.setDark(false);
    return _light();
  }

  static ThemeData _light() {
    final colorScheme = ColorScheme.light(
      primary: AppColors.deepEmerald,
      onPrimary: AppColors.cream,
      secondary: AppColors.mutedGold,
      onSecondary: AppColors.deepEmerald,
      surface: AppColors.warmIvory,
      onSurface: AppColors.textPrimary,
      surfaceContainerHighest: AppColors.parchment,
      error: AppColors.error,
      onError: Colors.white,
      outline: AppColors.borderLight,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.warmIvory,
      fontFamily: AppTypography.latinFontFamily,
      textTheme: _textTheme(Brightness.light),
      appBarTheme: _appBar(),
      filledButtonTheme: _filledButtons(),
      dialogTheme: _dialogs(),
      bottomSheetTheme: _sheets(),
      // A switch that is off has to look off. The default off state is a white
      // thumb on a pale track, which on this card is an empty pill and says
      // nothing about whether the thing is on.
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.mutedGoldLight
                : AppColors.mutedGreen),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.mutedGoldLight.withOpacity(0.45)
                : AppColors.mutedGreen.withOpacity(0.22)),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      cardTheme: CardTheme(
        color: AppColors.cardDark,
        surfaceTintColor: Colors.transparent,
        shadowColor: const Color(0x26000000),
        elevation: 1.5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.deepEmerald,
          foregroundColor: AppColors.cream,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.mutedGreen,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: AppColors.mutedGreen),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: AppColors.mutedGold, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.deepEmerald,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }

  static ThemeData get dark {
    AppColors.setDark(true);
    return _dark();
  }

  static ThemeData _dark() {
    final colorScheme = ColorScheme.dark(
      primary: AppColors.mutedGold,
      onPrimary: AppColors.deepEmerald,
      secondary: AppColors.mutedGreen,
      onSecondary: AppColors.cream,
      surface: AppColors.surfaceDark,
      onSurface: AppColors.textOnDark,
      surfaceContainerHighest: AppColors.cardDark,
      error: AppColors.error,
      onError: Colors.white,
      outline: AppColors.borderDark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.surfaceDark,
      fontFamily: AppTypography.latinFontFamily,
      textTheme: _textTheme(Brightness.dark),
      appBarTheme: _appBar(),
      filledButtonTheme: _filledButtons(),
      dialogTheme: _dialogs(),
      bottomSheetTheme: _sheets(),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.mutedGoldLight
                : AppColors.mutedGreen),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.mutedGoldLight.withOpacity(0.45)
                : AppColors.mutedGreen.withOpacity(0.22)),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      cardTheme: CardTheme(
        color: AppColors.cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.borderDark, width: 1),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.mutedGold,
          foregroundColor: AppColors.deepEmerald,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.cardDark,
        selectedItemColor: AppColors.mutedGold,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }

  static FilledButtonThemeData _filledButtons() => FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );

  static DialogTheme _dialogs() => DialogTheme(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      );

  static BottomSheetThemeData _sheets() => const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      );

  static TextTheme _textTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? AppColors.textOnDark : AppColors.textPrimary;
    final secondary = isDark ? AppColors.textMuted : AppColors.textSecondary;

    return TextTheme(
      displayLarge: AppTypography.displayLarge.copyWith(color: primary),
      headlineMedium: AppTypography.headlineMedium.copyWith(color: primary),
      titleLarge: AppTypography.titleLarge.copyWith(color: primary),
      bodyLarge: AppTypography.bodyLarge.copyWith(color: primary),
      bodyMedium: AppTypography.bodyMedium.copyWith(color: secondary),
      labelLarge: AppTypography.labelLarge.copyWith(color: primary),
      bodySmall: AppTypography.caption.copyWith(color: secondary),
    );
  }
}
