import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:jhijri/jHijri.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// شاشة الأذان: the full-screen page that takes over when a prayer comes in.
///
/// It is a route, not a dialog, because the full-screen intent and the
/// unlocked-without-overlay path both have to land on it and it has to stay
/// put while the adhan plays. Everything it shows is passed in: the prayer, its
/// time, the place, the reciter, and how far the recording has got.
///
/// The post-adhan dua is the one the app already ships in «أذكار الآذان», so
/// nothing here is typed from memory.
class AdhanScreen extends StatelessWidget {
  const AdhanScreen({
    super.key,
    required this.prayer,
    required this.at,
    this.place = 'القاهرة',
    this.reciter,
    this.hijriDate,
    this.elapsed = Duration.zero,
    this.total = const Duration(minutes: 3, seconds: 12),
    this.dua,
    this.onStop,
    this.onHide,
  });

  /// صلاة الفجر، صلاة المغرب: the label as the schedule names it.
  final String prayer;
  final DateTime at;
  final String place;
  final String? reciter;

  /// «٩ رجب ١٤٤٨ ه» — computed by the caller, which already knows the Hijri
  /// conversion.
  final String? hijriDate;

  final Duration elapsed;
  final Duration total;

  /// The dua shown in the card. Left null the card is not drawn, so the screen
  /// never shows a heading with nothing under it.
  final String? dua;

  final VoidCallback? onStop;
  final VoidCallback? onHide;

  /// «٩ رجب ١٤٤٨ ه» for a date, read from the Umm al-Qura calendar the app
  /// already uses for Ramadan and the two Eids.
  static String hijriFor(DateTime date) {
    final hijri = JHijri(fDate: date);
    return '${arabicDigits(hijri.day)} ${_hijriMonths[hijri.month - 1]} '
        '${arabicDigits(hijri.year)} ه';
  }

  static const List<String> _hijriMonths = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
    'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? AppColors.cream : AppColors.textPrimary;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF101F20) : const Color(0xFFF8F4E8),
      body: Stack(
        fit: StackFit.expand,
        children: [
          _Backdrop(dark: dark),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SizedBox(
                height: constraints.maxHeight,
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (hijriDate != null)
                          Text(
                            hijriDate!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 13,
                                color: ink.withOpacity(0.72)),
                          ),
                        const SizedBox(height: 18),
                        _GoldRuleLine(text: 'حان الآن موعد أذان'),
                        const SizedBox(height: 6),
                        // The name and its time sit inside the rings, the way
                        // the reference frames them.
                        Expanded(
                          child: Center(
                            child: _Rings(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(horizontal: 12),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        prayer,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily:
                                              AppTypography.quranFontFamily,
                                          fontSize: 76,
                                          height: 1.25,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _time(at),
                                    style: TextStyle(
                                        fontFamily:
                                            AppTypography.arabicUiFontFamily,
                                        fontSize: 34,
                                        fontWeight: FontWeight.w600,
                                        color: ink),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    place,
                                    style: TextStyle(
                                        fontFamily:
                                            AppTypography.arabicUiFontFamily,
                                        fontSize: 12.5,
                                        color: ink.withOpacity(0.7)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (dua != null)
                          _DuaCard(text: dua!, dark: dark, ink: ink),
                        const SizedBox(height: 14),
                        _Progress(
                          elapsed: elapsed,
                          total: total,
                          ink: ink,
                        ),
                        if (reciter != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            reciter!,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 13,
                                color: ink.withOpacity(0.85)),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _Pill(
                                label: 'إيقاف الأذان',
                                filled: true,
                                ink: ink,
                                onTap: onStop ?? () {},
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _Pill(
                                label: 'إخفاء',
                                filled: false,
                                ink: ink,
                                onTap: onHide ??
                                    () {
                                      if (context.canPop()) {
                                        context.pop();
                                      } else {
                                        context.go('/home');
                                      }
                                    },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ١١:٥٢ ص — the way the rest of the app writes a time.
  static String _time(DateTime at) {
    final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final minute = at.minute.toString().padLeft(2, '0');
    final suffix = at.hour < 12 ? 'ص' : 'م';
    return '${arabicDigits(hour)}:${arabicDigits(minute)} $suffix';
  }
}

/// The ground: a deep wash with a soft light behind the name, and a faint
/// silhouette of a mosque drawn in code. A photographic backdrop would be
/// richer, but a photo has to be his or properly licensed, so the code draws
/// what it can and says so.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.dark});
  final bool dark;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _BackdropPainter(dark: dark),
        child: const SizedBox.expand(),
      );
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter({required this.dark});
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final top = dark ? const Color(0xFF16241F) : const Color(0xFFF8F4E8);
    final bottom = dark ? const Color(0xFF0B1413) : const Color(0xFFE9E1CC);
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, bottom],
          ).createShader(rect));

    // The glow behind the name.
    final glow = Rect.fromCircle(
        center: Offset(size.width * 0.5, size.height * 0.34),
        radius: size.width * 0.75);
    canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFD9B569).withOpacity(dark ? 0.16 : 0.22),
              const Color(0xFFD9B569).withOpacity(0.0),
            ],
          ).createShader(glow));
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => old.dark != dark;
}

/// «حان الآن موعد أذان» between two short gold rules.
class _GoldRuleLine extends StatelessWidget {
  const _GoldRuleLine({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const Expanded(child: _Rule()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              text,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGold),
            ),
          ),
          const Expanded(child: _Rule()),
        ],
      );
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        color: AppColors.mutedGold.withOpacity(0.55),
      );
}

/// The faint concentric circles behind the prayer name.
class _Rings extends StatelessWidget {
  const _Rings({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _RingPainter(),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          child: child,
        ),
      );
}

class _RingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final maxRadius = math.min(size.width, size.height) * 0.52;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = AppColors.mutedGoldLight.withOpacity(0.18);
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(centre, maxRadius * i / 3, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) => false;
}

/// «الدعاء بعد الأذان» in a translucent rounded card, the dua in gold.
class _DuaCard extends StatelessWidget {
  const _DuaCard({required this.text, required this.dark, required this.ink});
  final String text;
  final bool dark;
  final Color ink;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: BoxDecoration(
          color: dark
              ? Colors.white.withOpacity(0.06)
              : Colors.white.withOpacity(0.55),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
              color: dark
                  ? Colors.white.withOpacity(0.10)
                  : AppColors.mutedGold.withOpacity(0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'الدعاء بعد الأذان',
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: dark
                      ? AppColors.cream.withOpacity(0.9)
                      : AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontFamily: AppTypography.quranFontFamily,
                  fontSize: 19,
                  height: 1.75,
                  color: AppColors.mutedGoldLight),
            ),
          ],
        ),
      );
}

/// The thin bar with elapsed and total, as the reference has it.
class _Progress extends StatelessWidget {
  const _Progress({required this.elapsed, required this.total, required this.ink});
  final Duration elapsed;
  final Duration total;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final totalSeconds = total.inSeconds == 0 ? 1 : total.inSeconds;
    final value = (elapsed.inSeconds / totalSeconds).clamp(0.0, 1.0);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 5,
            backgroundColor: ink.withOpacity(0.18),
            valueColor: AlwaysStoppedAnimation(AppColors.mutedGoldLight),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(_clock(total),
                style: TextStyle(
                    fontSize: 11.5,
                    fontFamily: AppTypography.arabicUiFontFamily,
                    color: ink.withOpacity(0.6))),
            const Spacer(),
            Text(_clock(elapsed),
                style: TextStyle(
                    fontSize: 11.5,
                    fontFamily: AppTypography.arabicUiFontFamily,
                    color: ink.withOpacity(0.6))),
          ],
        ),
      ],
    );
  }

  static String _clock(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '${arabicDigits(m).padLeft(2, '٠')}:'
        '${arabicDigits(s).padLeft(2, '٠')}';
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.filled,
    required this.ink,
    required this.onTap,
  });
  final String label;
  final bool filled;
  final Color ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? AppColors.mutedGoldLight : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
                color: filled
                    ? AppColors.mutedGoldLight
                    : ink.withOpacity(0.35)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: filled ? const Color(0xFF14211B) : ink,
            ),
          ),
        ),
      );
}
