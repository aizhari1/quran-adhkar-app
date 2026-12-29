/// Two stronger treatments of the home screen, for him to choose between.
///
/// Neither is wired to the router: they are the same widgets the app would
/// ship, rendered at a phone's size, so what he picks is what can be built.
///
/// What makes them stronger than the shipped screen, in the order the
/// complaint named them: a ground with a geometric lattice instead of flat
/// cream, a display face carrying the title, icons with weight behind them, a
/// clear size ladder so the eye lands on the next prayer, and gold used as
/// structure (rules, frames, bands) rather than as a hairline.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';

/// The five prayers, as the home screen shows them.
const List<(String, String, AppIcon, bool)> _prayers = [
  ('الفجر', '٥:١٩ ص', AppIcon.sunrise, true),
  ('الظهر', '١١:٥٨ ص', AppIcon.sun, false),
  ('العصر', '٣:٤٤ م', AppIcon.sunLow, false),
  ('المغرب', '٦:٠٢ م', AppIcon.sunLow, false),
  ('العشاء', '٧:٢٦ م', AppIcon.moon, false),
];

/// The lattice behind the surface: an eight-fold girih worked as a net of
/// interlaced squares and circles, drawn thin and low so it reads as paper
/// with a weave rather than as decoration. No star shapes: the lines only
/// ever cross.
class GirihNet extends StatelessWidget {
  const GirihNet({super.key, required this.colour, this.opacity = 0.06});

  final Color colour;
  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(
          painter: _Girih(colour.withOpacity(opacity)),
          size: Size.infinite,
        ),
      );
}

class _Girih extends CustomPainter {
  _Girih(this.colour);
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    const step = 64.0;
    for (var y = -step; y < size.height + step; y += step) {
      for (var x = -step; x < size.width + step; x += step) {
        // A square turned forty-five degrees inside each cell, and the circle
        // that passes through its corners: the oldest net in the vocabulary,
        // and it never closes into a star.
        final rect = Rect.fromCenter(
            center: Offset(x, y), width: step * 0.62, height: step * 0.62);
        canvas.drawRect(rect, paint);
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(math.pi / 4);
        canvas.drawRect(rect, paint);
        canvas.restore();
        canvas.drawCircle(Offset(x, y), step * 0.44, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Girih old) => old.colour != colour;
}

/// A gold rule with a small diamond at its centre: the app's own divider.
class GoldRule extends StatelessWidget {
  const GoldRule({super.key, this.width = 64, this.thickness = 1.4});
  final double width;
  final double thickness;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: 10,
        child: CustomPaint(painter: _Rule(AppColors.mutedGold, thickness)),
      );
}

class _Rule extends CustomPainter {
  _Rule(this.colour, this.thickness);
  final Color colour;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final paint = Paint()
      ..color = colour
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, y), Offset(size.width * 0.4, y), paint);
    canvas.drawLine(
        Offset(size.width * 0.6, y), Offset(size.width, y), paint);
    canvas.save();
    canvas.translate(size.width / 2, y);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 5, height: 5), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Rule old) => old.colour != colour;
}

/// The light treatment: cream paper with a lattice, a display title, weight
/// behind every icon.
class HomeLightMockup extends StatelessWidget {
  const HomeLightMockup({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF0),
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFDFCF6), Color(0xFFF3F1E4)],
                ),
              ),
            ),
          ),
          Positioned.fill(
              child: GirihNet(colour: AppColors.deepEmerald, opacity: 0.05)),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 26),
              children: [
                // The head: a display face, a gold rule, the date under it.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('مُذكِّر',
                            style: TextStyle(
                                fontFamily: AppTypography.classicArabic,
                                fontSize: 40,
                                height: 1.0,
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepEmerald)),
                        const SizedBox(height: 6),
                        const GoldRule(width: 74),
                        const SizedBox(height: 6),
                        Text('١٨ رجب ١٤٤٨ · الأحد ٢٧ ديسمبر',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 12,
                                color: AppColors.textSecondary)),
                      ],
                    ),
                    const Spacer(),
                    _WeightedIconButton(AppIcon.gear, filled: true),
                  ],
                ),
                const SizedBox(height: 18),

                // The next prayer: the largest thing on the screen, in a card
                // with a gold band across its head.
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.deepEmerald,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.deepEmerald.withOpacity(0.28),
                          blurRadius: 24,
                          offset: const Offset(0, 12)),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 6,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [
                            Color(0xFFB08A3E),
                            Color(0xFFE7C77E),
                            Color(0xFFB08A3E)
                          ]),
                          borderRadius: BorderRadius.vertical(
                              top: Radius.circular(24)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                        child: Column(
                          children: [
                            Text('الصلاة القادمة',
                                style: TextStyle(
                                    fontFamily:
                                        AppTypography.arabicUiFontFamily,
                                    fontSize: 12.5,
                                    letterSpacing: 0.6,
                                    color: const Color(0xFFD9B569))),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text('المغرب',
                                    style: TextStyle(
                                        fontFamily:
                                            AppTypography.classicArabic,
                                        fontSize: 30,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFFFBF9F1))),
                                const SizedBox(width: 12),
                                Text('٦:٠٢ م',
                                    style: TextStyle(
                                        fontFamily:
                                            AppTypography.classicArabic,
                                        fontSize: 44,
                                        height: 1.0,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFFE7C77E))),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: 0.62,
                                minHeight: 8,
                                backgroundColor: Colors.white24,
                                valueColor: const AlwaysStoppedAnimation(
                                    Color(0xFFE7C77E)),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text('باقي ٣٧ دقيقة',
                                style: TextStyle(
                                    fontFamily:
                                        AppTypography.arabicUiFontFamily,
                                    fontSize: 12,
                                    color: const Color(0xFFD9B569))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                _SectionLabel('مواقيت اليوم', light: true),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final p in _prayers)
                      Expanded(
                        child: _PrayerTile(
                          name: p.$1,
                          time: p.$2,
                          icon: p.$3,
                          next: p.$4,
                          light: true,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 22),

                _SectionLabel('اقرأ', light: true),
                const SizedBox(height: 10),
                // The reading block: dark on light, framed in gold.
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  decoration: BoxDecoration(
                    color: AppColors.deepEmerald,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFD9B569), width: 1.4),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: const Color(0xFFD9B569), width: 1.4),
                        ),
                        child: const Center(
                            child: AppIconView(AppIcon.mushafOpen,
                                size: 26, color: Color(0xFFE7C77E))),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('سورة التكوير',
                                style: TextStyle(
                                    fontFamily: AppTypography.classicArabic,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFFBF9F1))),
                            const SizedBox(height: 2),
                            Text('صفحة ٥٨٦ · آخر قراءة',
                                style: TextStyle(
                                    fontFamily:
                                        AppTypography.arabicUiFontFamily,
                                    fontSize: 11.5,
                                    color: const Color(0xFFD9B569))),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7C77E),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text('كمّل',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.deepEmerald)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                _SectionLabel('الأقسام', light: true),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.86,
                  children: const [
                    _WeightedTile(AppIcon.quran, 'المصحف'),
                    _WeightedTile(AppIcon.adhkar, 'الأذكار'),
                    _WeightedTile(AppIcon.tasbeeh, 'السبحة'),
                    _WeightedTile(AppIcon.compass, 'القبلة'),
                    _WeightedTile(AppIcon.bookmark, 'الأحاديث'),
                    _WeightedTile(AppIcon.calendar, 'التقويم'),
                    _WeightedTile(AppIcon.headphones, 'الصوتيات'),
                    _WeightedTile(AppIcon.more, 'الكل'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The dark treatment: deeper surfaces, colour blocks that separate the
/// sections, gold carrying the structure.
class HomeDarkMockup extends StatelessWidget {
  const HomeDarkMockup({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F0C),
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0F1511), Color(0xFF080B09)],
                ),
              ),
            ),
          ),
          Positioned.fill(
              child: GirihNet(colour: const Color(0xFFE7C77E), opacity: 0.05)),
          SafeArea(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // The head is its own block, with a gold hairline under it.
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                  decoration: const BoxDecoration(
                    color: Color(0xFF13251C),
                    border: Border(
                        bottom: BorderSide(color: Color(0xFFB08A3E), width: 1.2)),
                  ),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('مُذكِّر',
                              style: TextStyle(
                                  fontFamily: AppTypography.classicArabic,
                                  fontSize: 38,
                                  height: 1.0,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFFE7C77E))),
                          const SizedBox(height: 4),
                          Text('١٨ رجب ١٤٤٨ · الأحد',
                              style: TextStyle(
                                  fontFamily: AppTypography.arabicUiFontFamily,
                                  fontSize: 12,
                                  color: const Color(0xFFA9B79F))),
                        ],
                      ),
                      const Spacer(),
                      _WeightedIconButton(AppIcon.gear, dark: true),
                    ],
                  ),
                ),

                // The next prayer as a wide band: the gold bar at its right
                // edge is the structure, not a border.
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16221A),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF2C3A2E)),
                  ),
                  child: Row(
                    children: [
                      Container(
                          width: 5,
                          height: 118,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFE7C77E), Color(0xFFB08A3E)],
                            ),
                            borderRadius: BorderRadius.horizontal(
                                right: Radius.circular(6)),
                          )),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('المغرب · الصلاة القادمة',
                                  style: TextStyle(
                                      fontFamily:
                                          AppTypography.arabicUiFontFamily,
                                      fontSize: 12,
                                      letterSpacing: 0.8,
                                      color: const Color(0xFFE7C77E))),
                              const SizedBox(height: 2),
                              Text('٦:٠٢ م',
                                  style: TextStyle(
                                      fontFamily:
                                          AppTypography.classicArabic,
                                      fontSize: 46,
                                      height: 1.1,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFFFBF9F1))),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: 0.62,
                                  minHeight: 6,
                                  backgroundColor: const Color(0xFF2C3A2E),
                                  valueColor: const AlwaysStoppedAnimation(
                                      Color(0xFFE7C77E)),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text('باقي ٣٧ دقيقة',
                                  style: TextStyle(
                                      fontFamily:
                                          AppTypography.arabicUiFontFamily,
                                      fontSize: 11.5,
                                      color: const Color(0xFFA9B79F))),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // The five prayers as one strip of blocks.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                  child: Row(
                    children: [
                      for (var i = 0; i < _prayers.length; i++)
                        Expanded(
                          child: Container(
                            margin: EdgeInsets.only(right: i == 0 ? 0 : 6),
                            padding:
                                const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _prayers[i].$4
                                  ? const Color(0xFF23402D)
                                  : const Color(0xFF141C16),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color: _prayers[i].$4
                                      ? const Color(0xFFE7C77E)
                                      : const Color(0xFF232E25),
                                  width: _prayers[i].$4 ? 1.2 : 1),
                            ),
                            child: Column(
                              children: [
                                AppIconView(_prayers[i].$3,
                                    size: 19,
                                    color: _prayers[i].$4
                                        ? const Color(0xFFE7C77E)
                                        : const Color(0xFF8FA089)),
                                const SizedBox(height: 6),
                                Text(_prayers[i].$1,
                                    style: TextStyle(
                                        fontFamily: AppTypography
                                            .arabicUiFontFamily,
                                        fontSize: 10.5,
                                        color: const Color(0xFFD8DFD0))),
                                const SizedBox(height: 2),
                                Text(_prayers[i].$2,
                                    style: TextStyle(
                                        fontFamily:
                                            AppTypography.arabicUiFontFamily,
                                        fontSize: 9.5,
                                        color: const Color(0xFF8FA089))),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    Text('من القرآن',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
                            letterSpacing: 0.8,
                            color: const Color(0xFFE7C77E))),
                    const SizedBox(width: 10),
                    const Expanded(
                        child: Divider(color: Color(0xFF2C3A2E), height: 1)),
                  ]),
                ),
                const SizedBox(height: 12),

                // The ayah block: the one place on the screen where the gold
                // frame does the work of a border and the text is the light.
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16221A),
                    border: Border.all(color: const Color(0xFFB08A3E), width: 1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    children: [
                      Text('طه ١١٤',
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 11.5,
                              color: const Color(0xFFE7C77E))),
                      const SizedBox(height: 10),
                      Text(
                        'وَقُل رَّبِّ زِدْنِي عِلْمًا',
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontFamily: AppTypography.quranFontFamily,
                            fontSize: 27,
                            height: 1.7,
                            color: const Color(0xFFF3F0E4)),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          _FlatAction(AppIcon.headphones, 'اسمع'),
                          _FlatAction(AppIcon.mushafOpen, 'اقرأ'),
                          _FlatAction(AppIcon.more, 'المزيد'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    Text('الأقسام',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
                            letterSpacing: 0.8,
                            color: const Color(0xFFE7C77E))),
                    const SizedBox(width: 10),
                    const Expanded(
                        child: Divider(color: Color(0xFF2C3A2E), height: 1)),
                  ]),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.92,
                    children: const [
                      _BlockTile(AppIcon.quran, 'المصحف'),
                      _BlockTile(AppIcon.adhkar, 'الأذكار'),
                      _BlockTile(AppIcon.tasbeeh, 'السبحة'),
                      _BlockTile(AppIcon.compass, 'القبلة'),
                      _BlockTile(AppIcon.bookmark, 'الأحاديث'),
                      _BlockTile(AppIcon.calendar, 'التقويم'),
                      _BlockTile(AppIcon.headphones, 'الصوتيات'),
                      _BlockTile(AppIcon.more, 'الكل'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.light = false});
  final String text;
  final bool light;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(width: 18, height: 2.4, color: AppColors.mutedGold),
          const SizedBox(width: 8),
          Text(text,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                  color: light ? AppColors.deepEmerald : const Color(0xFFE7C77E))),
        ],
      );
}

class _WeightedIconButton extends StatelessWidget {
  const _WeightedIconButton(this.icon, {this.dark = false, this.filled = false});
  final AppIcon icon;
  final bool dark;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF16221A) : AppColors.deepEmerald,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFB08A3E), width: 1.2),
        ),
        child: Center(
            child: AppIconView(icon,
                size: 21,
                strokeWidth: 2.0,
                color: dark ? const Color(0xFFE7C77E) : const Color(0xFFFBF9F1))),
      );
}

/// A prayer tile in the light treatment: a filled disc behind the icon so the
/// icon has weight, the name and time in a clear ladder.
class _PrayerTile extends StatelessWidget {
  const _PrayerTile({
    required this.name,
    required this.time,
    required this.icon,
    required this.next,
    this.light = true,
  });

  final String name;
  final String time;
  final AppIcon icon;
  final bool next;
  final bool light;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: next ? AppColors.deepEmerald : const Color(0xFFEDE9DA),
              shape: BoxShape.circle,
              border: Border.all(
                  color: next
                      ? const Color(0xFFE7C77E)
                      : const Color(0xFFD8D2BE),
                  width: next ? 1.6 : 1),
            ),
            child: Center(
                child: AppIconView(icon,
                    size: 20,
                    strokeWidth: 2.0,
                    color: next
                        ? const Color(0xFFE7C77E)
                        : AppColors.textSecondary)),
          ),
          const SizedBox(height: 6),
          Text(name,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11,
                  fontWeight: next ? FontWeight.w600 : FontWeight.w400,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(time,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 10,
                  color: next ? AppColors.mutedGold : AppColors.textSecondary)),
        ],
      );
}

/// A section tile in the light treatment: a cream card, a gold hairline, a
/// filled disc behind the icon.
class _WeightedTile extends StatelessWidget {
  const _WeightedTile(this.icon, this.label);
  final AppIcon icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2DCC6)),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF3B3A2A).withOpacity(0.06),
                blurRadius: 10,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF2E4),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFD9D3BC)),
              ),
              child: Center(
                  child: AppIconView(icon,
                      size: 22,
                      strokeWidth: 2.1,
                      color: AppColors.deepEmerald)),
            ),
            const SizedBox(height: 8),
            Text(label,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11,
                    color: AppColors.textPrimary)),
          ],
        ),
      );
}

class _BlockTile extends StatelessWidget {
  const _BlockTile(this.icon, this.label);
  final AppIcon icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: const Color(0xFF141C16),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF232E25)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIconView(icon,
                size: 22, strokeWidth: 2.0, color: const Color(0xFFE7C77E)),
            const SizedBox(height: 7),
            Text(label,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 10.5,
                    color: const Color(0xFFD8DFD0))),
          ],
        ),
      );
}

class _FlatAction extends StatelessWidget {
  const _FlatAction(this.icon, this.label);
  final AppIcon icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          children: [
            AppIconView(icon,
                size: 19, strokeWidth: 1.9, color: const Color(0xFFE7C77E)),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 9.5,
                    color: const Color(0xFFA9B79F))),
          ],
        ),
      );
}
