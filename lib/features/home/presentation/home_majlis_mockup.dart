/// The home screen in the spirit he pointed at, built from artwork we own.
///
/// The hero is not drawn: the band at the top is the 1441H plate's own
/// surah band — the Complex's printed ornament, gold bar and lobed cartouche —
/// cropped from our own page images and used at full width. Nothing here is
/// traced from another app, and there are no stars.
library;

import 'package:flutter/material.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import 'home_mockups.dart' show GirihNet;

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
          Positioned.fill(child: GirihNet(colour: _gold, opacity: 0.045)),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.only(top: 6, bottom: 20),
              children: [
                // The Complex's band, at full width. The cartouche in it is
                // the shape the printed page puts the surah name in, so the
                // name goes inside it, sized to the shape.
                SizedBox(
                  height: 88,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Image.asset('assets/images/orn_band.png',
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            filterQuality: FilterQuality.high),
                      ),
                      Positioned.fill(
                        child: Align(
                          alignment: const Alignment(0, 0.303),
                          child: Text('مُذكِّر',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontFamily: AppTypography.classicArabic,
                                  fontSize: 21,
                                  height: 1.0,
                                  fontWeight: FontWeight.w700,
                                  color: _groundTop)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text('الأحد ٢٧ ديسمبر · ١٨ رجب ١٤٤٨',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 11.5,
                        color: _muted)),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      const _HeroCard(),
                      const SizedBox(height: 16),
                      const _PrayerBoard(),
                      const SizedBox(height: 18),
                      const _ReadingCard(),
                      const SizedBox(height: 18),
                      Row(children: [
                        Text('مختارات لك',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: _goldLight)),
                        const SizedBox(width: 10),
                        const Expanded(
                            child: Divider(color: Color(0xFF2B3A2E))),
                      ]),
                      const SizedBox(height: 12),
                      const Row(
                        children: [
                          Expanded(
                              child: _PickCard(
                                  AppIcon.adhkar, 'أذكار الصباح', '٢٤ ذكرًا')),
                          SizedBox(width: 10),
                          Expanded(
                              child: _PickCard(
                                  AppIcon.tasbeeh, 'سبحة', '٣٣ · ١٠٠')),
                          SizedBox(width: 10),
                          Expanded(
                              child: _PickCard(
                                  AppIcon.quran, 'ورد اليوم', 'صفحة ٥٨٦')),
                        ],
                      ),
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

/// The next prayer: the plate's own gold hairline, a lit surface, the time in
/// the display face.
class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withOpacity(0.7), width: 1.3),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.55),
              blurRadius: 26,
              offset: const Offset(0, 14)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1E3A2C), Color(0xFF12241B)],
            ),
          ),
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
                      fontSize: 28,
                      height: 1.0,
                      fontWeight: FontWeight.w700,
                      color: _cream)),
              const SizedBox(height: 2),
              Text('٦:٠٢ م',
                  style: TextStyle(
                      fontFamily: AppTypography.classicArabic,
                      fontSize: 42,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                      color: _goldLight,
                      shadows: const [
                        Shadow(color: Color(0x55F0D79B), blurRadius: 18)
                      ])),
              const SizedBox(height: 4),
              Text('باقي ٣٧ دقيقة',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11.5,
                      color: _muted)),
              const SizedBox(height: 9),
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
      ),
    );
  }
}

class _PrayerBoard extends StatelessWidget {
  const _PrayerBoard();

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
              padding: const EdgeInsets.symmetric(vertical: 3),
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
            padding: const EdgeInsets.symmetric(vertical: 9),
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
              size: 17, strokeWidth: 1.9, color: lit ? _gold : _muted),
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

class _ReadingCard extends StatelessWidget {
  const _ReadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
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
                            fontSize: 22,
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
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2A21),
                  shape: BoxShape.circle,
                  border: Border.all(color: _gold, width: 1.3),
                ),
                child: const Center(
                    child: AppIconView(AppIcon.mushafOpen,
                        size: 21, strokeWidth: 1.9, color: _goldLight)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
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
        padding: const EdgeInsets.all(10),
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
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _gold.withOpacity(0.6)),
              ),
              child: Center(
                  child: AppIconView(icon,
                      size: 17, strokeWidth: 1.9, color: _gold)),
            ),
            const SizedBox(height: 10),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: AppTypography.classicArabic,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _cream)),
            const SizedBox(height: 2),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 10,
                    color: _muted)),
          ],
        ),
      );
}
