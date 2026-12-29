/// The home screen in the spirit he pointed at: warm dark surfaces, a drawn
/// hero, gold carrying the structure, a display face that fills the width, and
/// cards that sit above the ground instead of on it.
///
/// Everything drawn here is ours: the arch is a mihrab outline worked from the
/// same geometry the app already uses, the lamp is a hanging lamp, the lattice
/// is the net in `home_mockups.dart`. Nothing is traced from his reference, and
/// there are no stars anywhere.
///
/// Not wired to the router: this is the screen as it would ship, rendered at a
/// phone's width so the choice is between builds, not pictures.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import 'home_mockups.dart' show GirihNet, GoldRule;

const Color _groundTop = Color(0xFF12201A);
const Color _groundBottom = Color(0xFF080C09);
const Color _card = Color(0xFF16241C);
const Color _cardEdge = Color(0xFF2B3A2E);
const Color _gold = Color(0xFFD9B569);
const Color _goldLight = Color(0xFFF0D79B);
const Color _cream = Color(0xFFF6F1E2);
const Color _muted = Color(0xFFA9B79F);

class HomeMajlisMockup extends StatelessWidget {
  const HomeMajlisMockup({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _groundBottom,
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_groundTop, Color(0xFF0D1512), _groundBottom],
                ),
              ),
            ),
          ),
          Positioned.fill(
              child: GirihNet(colour: _gold, opacity: 0.045)),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 26),
              children: [
                // The head: a small gold line, then the name in a display face
                // at nearly the full width, with the date under it.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _gold, width: 1.2),
                        color: const Color(0xFF1B2A21),
                      ),
                      child: const Center(
                          child: AppIconView(AppIcon.gear,
                              size: 19, strokeWidth: 1.9, color: _gold)),
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('مُذكِّر',
                            style: TextStyle(
                                fontFamily: AppTypography.classicArabic,
                                fontSize: 42,
                                height: 1.0,
                                fontWeight: FontWeight.w700,
                                color: _goldLight,
                                shadows: const [
                                  Shadow(
                                      color: Color(0x66D9B569), blurRadius: 18)
                                ])),
                        const SizedBox(height: 4),
                        Text('الأحد ٢٧ ديسمبر · ١٨ رجب ١٤٤٨',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 11,
                                color: _muted)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // The hero: our own arch, a hanging lamp inside it, and the
                // next prayer under the arch's point.
                const _HeroCard(),
                const SizedBox(height: 16),

                // The five prayers: two columns, gold rules between them, the
                // next one lit.
                _PrayerBoard(),
                const SizedBox(height: 18),

                // A card with depth: the reading place.
                _ReadingCard(),
                const SizedBox(height: 18),

                Row(children: [
                  Text('مختارات لك',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _goldLight)),
                  const SizedBox(width: 10),
                  const Expanded(child: Divider(color: Color(0xFF2B3A2E))),
                ]),
                const SizedBox(height: 12),
                SizedBox(
                  height: 132,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: const [
                      _PickCard(AppIcon.adhkar, 'أذكار الصباح', '٢٤ ذكرًا'),
                      _PickCard(AppIcon.tasbeeh, 'سبحة', '٣٣ · ١٠٠'),
                      _PickCard(AppIcon.quran, 'ورد اليوم', 'صفحة ٥٨٦'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The arch: a mihrab outline in gold over a night gradient, a hanging lamp
/// drawn from three circles and a chain, and the next prayer sitting inside.
class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withOpacity(0.75), width: 1.4),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.55),
              blurRadius: 26,
              offset: const Offset(0, 14)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF1B3529), Color(0xFF12241B)],
                  ),
                ),
              ),
            ),
            Positioned.fill(
                child: CustomPaint(painter: _ArchPainter())),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                children: [
                  Text('الصلاة القادمة',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 11.5,
                          letterSpacing: 1.2,
                          color: _gold)),
                  const SizedBox(height: 6),
                  Text('المغرب',
                      style: TextStyle(
                          fontFamily: AppTypography.classicArabic,
                          fontSize: 30,
                          height: 1.0,
                          fontWeight: FontWeight.w700,
                          color: _cream)),
                  const SizedBox(height: 2),
                  Text('٦:٠٢ م',
                      style: TextStyle(
                          fontFamily: AppTypography.classicArabic,
                          fontSize: 46,
                          height: 1.05,
                          fontWeight: FontWeight.w700,
                          color: _goldLight,
                          shadows: const [
                            Shadow(color: Color(0x55F0D79B), blurRadius: 16)
                          ])),
                  const SizedBox(height: 4),
                  Text('باقي ٣٧ دقيقة',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 11.5,
                          color: _muted)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 150,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: 0.62,
                        minHeight: 6,
                        backgroundColor: const Color(0xFF2B3A2E),
                        valueColor: const AlwaysStoppedAnimation(_gold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..color = _gold.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    // The mihrab: two shoulders and a point, drawn twice — the outer arch and
    // a second one inside it, which is how the shape is built in stone.
    for (final inset in [0.0, 14.0]) {
      final w = size.width - 48 - inset * 2;
      final left = (size.width - w) / 2;
      final bottom = size.height - 26 - inset;
      final shoulder = size.height * 0.42 + inset;
      final path = Path()
        ..moveTo(left, bottom)
        ..lineTo(left, shoulder)
        ..quadraticBezierTo(left + w * 0.18, size.height * 0.10 + inset,
            size.width / 2, size.height * 0.06 + inset)
        ..quadraticBezierTo(
            left + w * 0.82, size.height * 0.10 + inset, left + w, shoulder)
        ..lineTo(left + w, bottom);
      canvas.drawPath(path, gold);
    }

    // The lamp: a chain, a body, a light.
    final cx = size.width / 2;
    final lampTop = size.height * 0.13;
    canvas.drawLine(
        Offset(cx, 0),
        Offset(cx, lampTop),
        Paint()
          ..color = _gold.withOpacity(0.35)
          ..strokeWidth = 1);
    final body = Path()
      ..moveTo(cx - 13, lampTop + 10)
      ..lineTo(cx + 13, lampTop + 10)
      ..lineTo(cx + 8, lampTop + 30)
      ..lineTo(cx - 8, lampTop + 30)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0x33F0D79B));
    canvas.drawPath(body, gold);
    canvas.drawCircle(Offset(cx, lampTop + 20), 22,
        Paint()..color = const Color(0x18F0D79B));

    // A net of small circles across the lower field, the same vocabulary as
    // the ground, at a strength that stays behind the text.
    final dot = Paint()..color = _gold.withOpacity(0.10);
    for (var y = size.height * 0.62; y < size.height - 10; y += 22) {
      for (var x = 18.0; x < size.width; x += 22) {
        canvas.drawCircle(Offset(x, y), 1.4, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_ArchPainter old) => false;
}

/// The prayers as one board: two columns, the next one in a lit row.
class _PrayerBoard extends StatelessWidget {
  static const _rows = [
    ('الفجر', '٥:١٩ ص', AppIcon.sunrise),
    ('الشروق', '٦:٥٠ ص', AppIcon.sun),
    ('الظهر', '١١:٥٨ ص', AppIcon.sun),
    ('العصر', '٣:٤٤ م', AppIcon.sunLow),
    ('المغرب', '٦:٠٢ م', AppIcon.sunLow),
    ('العشاء', '٧:٢٦ م', AppIcon.moon),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardEdge),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.45),
              blurRadius: 18,
              offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < _rows.length; i += 2)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(child: _cell(_rows[i])),
                  Container(width: 1, height: 30, color: _cardEdge),
                  Expanded(child: _cell(_rows[i + 1])),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFF23402D),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _gold.withOpacity(0.5)),
            ),
            child: Text('سجّل صلاة صليتها',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _goldLight)),
          ),
        ],
      ),
    );
  }

  Widget _cell((String, String, AppIcon) row) {
    final lit = row.$1 == 'المغرب';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(children: [
          AppIconView(row.$3,
              size: 17,
              strokeWidth: 1.9,
              color: lit ? _gold : _muted),
          const SizedBox(width: 7),
          Text(row.$1,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12.5,
                  fontWeight: lit ? FontWeight.w600 : FontWeight.w400,
                  color: lit ? _goldLight : _cream)),
        ]),
        Text(row.$2,
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 11,
                color: lit ? _gold : _muted)),
      ],
    );
  }
}

/// The reading card: a framed block with the surah in a display face, and the
/// button in gold — the one place on the screen where gold is a surface.
class _ReadingCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withOpacity(0.55), width: 1.2),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 20,
              offset: const Offset(0, 12)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('آخر قراءة',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11,
                      letterSpacing: 1,
                      color: _gold)),
              const SizedBox(width: 10),
              const Expanded(child: Divider(color: Color(0xFF2B3A2E))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('سورة التكوير',
                        style: TextStyle(
                            fontFamily: AppTypography.classicArabic,
                            fontSize: 26,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: _cream)),
                    const SizedBox(height: 3),
                    Text('صفحة ٥٨٦',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 11.5,
                            color: _muted)),
                  ],
                ),
              ),
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2A21),
                  shape: BoxShape.circle,
                  border: Border.all(color: _gold, width: 1.3),
                ),
                child: const Center(
                    child: AppIconView(AppIcon.mushafOpen,
                        size: 25, strokeWidth: 1.9, color: _goldLight)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFE7C77E), Color(0xFFC9A45C)]),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('كمّل القراءة',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF14231A))),
          ),
        ],
      ),
    );
  }
}

class _PickCard extends StatelessWidget {
  const _PickCard(this.icon, this.title, this.subtitle);
  final AppIcon icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
        width: 150,
        margin: const EdgeInsets.only(left: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _cardEdge),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 14,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _gold.withOpacity(0.6)),
              ),
              child: Center(
                  child: AppIconView(icon,
                      size: 18, strokeWidth: 1.9, color: _gold)),
            ),
            const Spacer(),
            Text(title,
                style: TextStyle(
                    fontFamily: AppTypography.classicArabic,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _cream)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 10.5,
                    color: _muted)),
          ],
        ),
      );
}

/// Unused elsewhere, kept so the maths for the arch is in one place if the
/// card is ever drawn at another size.
double archPointHeight(double height) => height * 0.06 + math.min(14, height / 8);
