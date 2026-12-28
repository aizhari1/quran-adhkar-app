import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:jhijri/jHijri.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/glass.dart';

/// Which of the app's two treatments the adhan screen wears. Both carry the
/// same order and the same data; they differ in motif and in type, so the
/// screen can be picked rather than ported.
enum AdhanScreenStyle {
  /// An arch over the name, a star lattice in the ground, Amiri for the name.
  mihrab,

  /// One large eight-point star behind the name, the app's UI display type.
  star,
}

/// شاشة الأذان: the full-screen page that takes over when a prayer comes in.
///
/// A route, not a dialog: the full-screen intent and the unlocked-without
/// overlay path both land on it, and it has to stay put while the adhan plays.
///
/// The order down the page is fixed: Hijri date, «حان الآن موعد أذان», the
/// prayer, its time and place, the post-adhan dua, how far the recording has
/// got, the reciter, and the two actions. The dua is read from the app's own
/// adhkar data by the caller; nothing here is typed from memory.
class AdhanScreen extends StatelessWidget {
  const AdhanScreen({
    super.key,
    required this.prayer,
    required this.at,
    this.place = '',
    this.reciter,
    this.hijriDate,
    this.elapsed = Duration.zero,
    this.total = const Duration(minutes: 3, seconds: 12),
    this.dua,
    this.style = AdhanScreenStyle.mihrab,
    this.onStop,
    this.onHide,
  });

  final String prayer;
  final DateTime at;
  final String place;
  final String? reciter;
  final String? hijriDate;
  final Duration elapsed;
  final Duration total;
  final String? dua;
  final AdhanScreenStyle style;
  final VoidCallback? onStop;
  final VoidCallback? onHide;

  /// «١٠ رجب ١٤٤٨ ه», from the same Umm al-Qura calendar the app uses for
  /// Ramadan and the two Eids.
  static String hijriFor(DateTime date) {
    final hijri = JHijri(fDate: date);
    return '${arabicDigits(hijri.day)} ${_hijriMonths[hijri.month - 1]} '
        '${arabicDigits(hijri.year)} ه';
  }

  static const List<String> _hijriMonths = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
    'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];

  /// ٥:١٢ م — the way the rest of the app writes a time.
  static String timeLabel(DateTime at) {
    final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final minute = at.minute.toString().padLeft(2, '0');
    return '${arabicDigits(hour)}:${arabicDigits(minute)} '
        '${at.hour < 12 ? 'ص' : 'م'}';
  }

  @override
  Widget build(BuildContext context) {
    final mihrab = style == AdhanScreenStyle.mihrab;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: return Scaffold(
      backgroundColor: _Ground.top,
      body: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _Ground(style: style)),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SizedBox(
                height: constraints.maxHeight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hijriDate != null)
                        Text(
                          hijriDate!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12.5,
                            color: AppColors.cream.withOpacity(0.62),
                          ),
                        ),
                      const SizedBox(height: 14),
                      _Label(mihrab: mihrab),
                      const SizedBox(height: 10),
                      Expanded(
                        child: Center(
                          child: mihrab
                              ? _MihrabFrame(
                                  child: _NameBlock(
                                    mihrab: mihrab,
                                    prayer: prayer,
                                    at: at,
                                    place: place,
                                  ),
                                )
                              : _NameBlock(
                                  mihrab: mihrab,
                                  prayer: prayer,
                                  at: at,
                                  place: place,
                                ),
                        ),
                      ),
                      if (dua != null) ...[
                        const SizedBox(height: 10),
                        _DuaCard(text: dua!, mihrab: mihrab),
                      ],
                      const SizedBox(height: 12),
                      _Progress(elapsed: elapsed, total: total),
                      if (reciter != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          reciter!,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12.5,
                            color: AppColors.cream.withOpacity(0.78),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _Actions(
                        mihrab: mihrab,
                        onStop: onStop ?? () {},
                        onHide: onHide ??
                            () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go('/home');
                              }
                            },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    );;
  }
}

// ------------------------------------------------------------------ ground

/// The ground itself, and the two colours it runs between. No photo and no
/// copy of another product's composition: the app's own motif, drawn — a star
/// lattice for the arch treatment and one large eight-point star for the other.
class _Ground extends CustomPainter {
  _Ground({required this.style});
  final AdhanScreenStyle style;

  /// The dark ground both treatments sit on: the app's ink green, not black.
  static const Color top = Color(0xFF13211C);
  static const Color bottom = Color(0xFF0A120F);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_Ground.top, _Ground.bottom],
          ).createShader(rect));

    final gold = AppColors.mutedGold;
    if (style == AdhanScreenStyle.mihrab) {
      // A quiet lattice of small eight-point stars, the motif the app already
      // repeats elsewhere.
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = gold.withOpacity(0.10);
      const step = 46.0;
      for (var y = -step; y < size.height + step; y += step) {
        for (var x = -step; x < size.width + step; x += step) {
          _star(canvas, Offset(x + step / 2, y + step / 2), 7, paint);
        }
      }
      // The arch is not drawn here: it is drawn around the name, by
      // _MihrabFrame, so that it hugs the name instead of sitting in the middle
      // of the page with empty space under it.
    } else {
      // One large star behind the name, very faint.
      _star(
        canvas,
        Offset(size.width * 0.5, size.height * 0.34),
        size.width * 0.42,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = gold.withOpacity(0.22),
      );
      _star(
        canvas,
        Offset(size.width * 0.5, size.height * 0.34),
        size.width * 0.30,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = gold.withOpacity(0.14),
      );
    }
  }

  /// An eight-point star: two squares, one turned a quarter, which is how the
  /// motif is drawn everywhere else in the app.
  static void _star(Canvas canvas, Offset centre, double radius, Paint paint) {
    for (var turn = 0; turn < 2; turn++) {
      final path = Path();
      final rotation = turn * math.pi / 4;
      for (var i = 0; i < 4; i++) {
        final a = rotation + i * math.pi / 2;
        final point = Offset(
            centre.dx + radius * math.cos(a), centre.dy + radius * math.sin(a));
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _Ground old) => old.style != style;
}

// ------------------------------------------------------------------ header

class _Label extends StatelessWidget {
  const _Label({required this.mihrab});
  final bool mihrab;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIconView(AppIcon.star, size: 11, color: AppColors.mutedGold),
          const SizedBox(width: 10),
          Text(
            'حان الآن موعد أذان',
            style: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: mihrab ? 0 : 1.4,
              color: AppColors.mutedGold,
            ),
          ),
          const SizedBox(width: 10),
          AppIconView(AppIcon.star, size: 11, color: AppColors.mutedGold),
        ],
      );
}

class _NameBlock extends StatelessWidget {
  const _NameBlock({
    required this.mihrab,
    required this.prayer,
    required this.at,
    required this.place,
  });

  final bool mihrab;
  final String prayer;
  final DateTime at;
  final String place;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                prayer,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: mihrab
                      ? AppTypography.quranFontFamily
                      : AppTypography.arabicUiFontFamily,
                  fontSize: mihrab ? 82 : 62,
                  fontWeight: mihrab ? FontWeight.w400 : FontWeight.w700,
                  height: 1.15,
                  color: AppColors.cream,
                ),
              ),
            ),
          ),
          Container(
            width: mihrab ? 46 : 56,
            height: mihrab ? 1.2 : 1.4,
            margin: EdgeInsets.only(top: mihrab ? 10 : 8),
            color: AppColors.mutedGold.withOpacity(mihrab ? 0.62 : 0.7),
          ),
          const SizedBox(height: 10),
          Text(
            AdhanScreen.timeLabel(at),
            style: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: mihrab ? 30 : 30,
              fontWeight: FontWeight.w600,
              color: AppColors.cream.withOpacity(0.94),
            ),
          ),
          // The place is the user's own. When it is unknown the line is not
          // drawn at all: a placeholder city on the adhan screen would be a
          // claim about where the user is praying.
          if (place.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              place,
              style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 12,
                color: AppColors.cream.withOpacity(0.6),
              ),
            ),
          ],
        ],
      );
}

/// The niche the name stands in.
///
/// It is sized to the name block, not to the page: drawn on the page it left a
/// tall empty half under the name, which read as a screen that had not loaded.
/// Here the arch is the name's own frame — the apex just above it, the jambs
/// running down past the place, and a hairline across the foot.
class _MihrabFrame extends StatelessWidget {
  const _MihrabFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _ArchPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 54, 22, 34),
          child: child,
        ),
      );
}

class _ArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final radius = w / 2;
    final arch = Path()
      ..moveTo(0, h)
      ..lineTo(0, radius)
      ..arcToPoint(Offset(w, radius), radius: Radius.circular(radius))
      ..lineTo(w, h);
    canvas.drawPath(
        arch,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = AppColors.mutedGold.withOpacity(0.55));
    // A second, fainter line inside the first: the niche has thickness.
    final inner = Rect.fromLTWH(7, 7, w - 14, h - 7);
    final innerPath = Path()
      ..moveTo(inner.left, inner.bottom)
      ..lineTo(inner.left, inner.width / 2 + 7)
      ..arcToPoint(Offset(inner.right, inner.width / 2 + 7),
          radius: Radius.circular(inner.width / 2))
      ..lineTo(inner.right, inner.bottom);
    canvas.drawPath(
        innerPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = AppColors.mutedGold.withOpacity(0.24));
    // The foot: a short gold rule centred on the base line.
    canvas.drawLine(
        Offset(w / 2 - 26, h), Offset(w / 2 + 26, h),
        Paint()
          ..strokeWidth = 1.4
          ..color = AppColors.mutedGold.withOpacity(0.75));
  }

  @override
  bool shouldRepaint(covariant _ArchPainter old) => false;
}

// --------------------------------------------------------------------- dua

class _DuaCard extends StatelessWidget {
  const _DuaCard({required this.text, required this.mihrab});
  final String text;
  final bool mihrab;

  @override
  Widget build(BuildContext context) => GlassSurface(
        radius: mihrab ? 20 : 14,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        border: AppColors.mutedGold.withOpacity(0.30),
        tint: const Color(0xFF16241F).withOpacity(0.72),
        child: mihrab ? _mihrabCard() : _starCard(),
      );

  Widget _mihrabCard() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // A gold rule at the head of the line, the same device the app
              // uses elsewhere. A small icon here read as a stray mark floating
              // beside the heading, which is why it is gone.
              Container(
                width: 2.5,
                height: 13,
                decoration: BoxDecoration(
                  color: AppColors.mutedGold,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                'الدعاء بعد الأذان',
                style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTypography.quranFontFamily,
              fontSize: 18,
              height: 1.7,
              color: AppColors.cream.withOpacity(0.94),
            ),
          ),
        ],
      );

  Widget _starCard() => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: AppColors.mutedGold,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'الدعاء بعد الأذان',
                    style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      letterSpacing: 0.6,
                      color: AppColors.mutedGold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    text,
                    textAlign: TextAlign.right,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12.5,
                      height: 1.85,
                      color: AppColors.cream.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

// ----------------------------------------------------------------- progress

class _Progress extends StatelessWidget {
  const _Progress({required this.elapsed, required this.total});
  final Duration elapsed;
  final Duration total;

  @override
  Widget build(BuildContext context) {
    final totalSeconds = total.inSeconds == 0 ? 1 : total.inSeconds;
    final value = (elapsed.inSeconds / totalSeconds).clamp(0.0, 1.0);
    final left = total.inSeconds - elapsed.inSeconds;
    final remaining = Duration(seconds: left < 0 ? 0 : left);
    return Column(
      children: [
        // What the bar is, said out loud: the times at either end of a bare
        // track told nobody whether it was the adhan, the page, or a timer.
        // Both numbers carry a word: a bare pair of times gets reordered by
        // the bidi algorithm and the reader can meet the total first, so each
        // side says what its number is and there is nothing left to reorder.
        Row(
          children: [
            Text('الأذان · مضى ${_clock(elapsed)}',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFamily: AppTypography.arabicUiFontFamily,
                    color: AppColors.mutedGold.withOpacity(0.9))),
            const Spacer(),
            Text('المتبقي ${_clock(remaining)}',
                style: TextStyle(
                    fontSize: 12,
                    fontFamily: AppTypography.arabicUiFontFamily,
                    color: AppColors.cream.withOpacity(0.62))),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 4,
            backgroundColor: AppColors.cream.withOpacity(0.13),
            valueColor: AlwaysStoppedAnimation(AppColors.mutedGold),
          ),
        ),
      ],
    );
  }

  static String _clock(Duration d) =>
      '${arabicDigits(d.inMinutes).padLeft(2, '٠')}:'
      '${arabicDigits(d.inSeconds % 60).padLeft(2, '٠')}';
}

// ------------------------------------------------------------------ actions

class _Actions extends StatelessWidget {
  const _Actions({
    required this.mihrab,
    required this.onStop,
    required this.onHide,
  });

  final bool mihrab;
  final VoidCallback onStop;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) => mihrab
      // The arch treatment stacks them: one decision on top of the other.
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _primary('إيقاف الأذان', onStop),
            const SizedBox(height: 10),
            // «إخفاء» used to be bare text at 72% cream, which vanished against
            // the dark ground. It is an outlined button now, on the same gold
            // the screen uses, with full-strength ink; «إيقاف الأذان» stays the
            // filled one so it is still the stronger of the two.
            OutlinedButton(
              onPressed: onHide,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.cream,
                side: BorderSide(color: AppColors.mutedGold.withOpacity(0.65)),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('إخفاء',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 14.5,
                      color: AppColors.cream)),
            ),
          ],
        )
      // The star treatment puts the secondary aside and gives the primary the
      // width, which is how the app's own screens read.
      : Row(
          children: [
            Expanded(child: _primary('إيقاف الأذان', onStop)),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: onHide,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.cream,
                side: BorderSide(color: AppColors.mutedGold.withOpacity(0.55)),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('إخفاء',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 13.5)),
            ),
          ],
        );

  Widget _primary(String label, VoidCallback onTap) => FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.cream,
          foregroundColor: const Color(0xFF14211B),
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(mihrab ? 14 : 14)),
          textStyle: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: 14.5,
              fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      );
}
