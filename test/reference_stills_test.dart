// Three screens at 390dp in the language of the reference images: warm cream
// ground, a drawn arch where the references put a photograph, filled colour
// icon tiles, borderless shadowed cards, big display numerals, and a floating
// dock with one raised action. Material 3 Expressive is the frame.
//
// Compositions for judgement — not behind a route yet.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:adhan/adhan.dart';

import 'package:quran_adhkar_app/core/format/arabic_numbers.dart';
import 'package:quran_adhkar_app/core/theme/app_icons.dart';
import 'package:quran_adhkar_app/core/time/city_clock.dart';
import 'package:quran_adhkar_app/features/city_prayers/data/month_table.dart';
import 'package:quran_adhkar_app/features/home/data/prayer_moment.dart';
import 'package:quran_adhkar_app/features/prayer_times/data/cities.dart';
import 'package:quran_adhkar_app/core/theme/app_typography.dart';
import 'package:quran_adhkar_app/core/theme/expressive.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(
        ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('Amiri', ['assets/fonts/Amiri-Regular.ttf']);
  await _loadFont('IBMPlexSansArabic', [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

/// The app's own frame: MaterialApp with an Arabic locale and the global
/// delegates, exactly as `lib/main.dart` builds it. Without the locale the
/// MaterialApp resolves to English and inserts a left-to-right Directionality
/// above every screen, which mirrors the dock — the outer Directionality in a
/// test does not reach inside MaterialApp.
Widget _frame(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: Ex.theme(),
      locale: const Locale('ar'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar'), Locale('en')],
      home: Scaffold(body: child),
    );

TextStyle _display(double size, {Color color = Ex.ink}) => TextStyle(
    fontFamily: AppTypography.classicArabic,
    fontSize: size,
    height: 1.12,
    fontWeight: FontWeight.w700,
    color: color);

TextStyle _ui(double size,
        {FontWeight weight = FontWeight.w400, Color color = Ex.ink}) =>
    TextStyle(
        fontFamily: AppTypography.arabicUiFontFamily,
        fontSize: size,
        height: 1.55,
        fontWeight: weight,
        color: color);

/// Today on the Cairo clock, and the next of the day's prayers from the same
/// calculation the app's own card uses. The still carries the real date and a
/// real countdown, because a Qur'an app that misstates the day is worse than one
/// that looks plain.
class _Now {
  _Now._(this.date, this.moment);

  factory _Now.at(DateTime instant) {
    const city = PrayerCity('القاهرة', 30.0444, 31.2357);
    final cairo = wallClock(instant, city.timeZone);
    final row = monthRows(
      city: city,
      method: CalculationMethod.egyptian,
      madhab: Madhab.shafi,
      year: cairo.year,
      month: cairo.month,
    ).firstWhere((r) => r.date.day == cairo.day);
    return _Now._(formatDateArabic(cairo), prayerMoment(row, cairo));
  }

  final String date;
  final PrayerMoment moment;
}

/// Small text sitting on the head's wash.
TextStyle _onHead(double size, {FontWeight weight = FontWeight.w400}) =>
    _ui(size, weight: weight, color: Ex.groundLift);

// ── home ────────────────────────────────────────────────────────────────────

class _Home extends StatelessWidget {
  const _Home({required this.now});

  final _Now now;

  @override
  Widget build(BuildContext context) => DockScaffold(
        dock: const Dock(active: 0),
        child: ListView(
          padding: const EdgeInsets.only(bottom: Ex.dockInset),
              children: [
                SizedBox(
                  height: 268,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ArchHead(height: 268),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(now.date, style: _onHead(12)),
                            const SizedBox(height: 6),
                            Text(now.moment.title,
                                style: _display(30, color: Ex.groundLift)),
                            const SizedBox(height: 2),
                            // One fact per line: when a prayer's window is open
                            // the line is the next one's countdown, otherwise it
                            // is this prayer's clock time.
                            Text(
                                now.moment.due
                                    ? now.moment.detail
                                    : now.moment.time,
                                style: _onHead(13)),
                            const Spacer(),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 18,
                        right: 18,
                        bottom: 0,
                        child: Row(
                          children: const [
                            Expanded(
                                child: NumberTile(
                                    number: '٦٠٤',
                                    label: 'صفحة مصحف',
                                    tint: Ex.green,
                                    onTint: Ex.groundLift)),
                            SizedBox(width: 10),
                            Expanded(
                                child: NumberTile(
                                    number: '٣٤٬٥٣٢',
                                    label: 'حديثًا مسندًا')),
                            SizedBox(width: 10),
                            Expanded(
                                child: NumberTile(
                                    number: '٢٤٦',
                                    label: 'قارئًا',
                                    tint: Ex.goldLight,
                                    onTint: Ex.greenDeep)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('متابعة',
                              style: _ui(15, weight: FontWeight.w700)),
                          const Spacer(),
                          Text('الكل', style: _ui(12, color: Ex.mist)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SoftCard(
                        child: Row(
                          children: [
                            const IconTile(icon: AppIcon.mushafOpen, color: Ex.green),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('سورة الكهف',
                                      style: _ui(14, weight: FontWeight.w600)),
                                  Text('توقفت عند الآية ٤٧',
                                      style: _ui(11.5, color: Ex.mist)),
                                ],
                              ),
                            ),
                            AppIconView(AppIcon.play,
                                size: 20, color: Ex.green, filled: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: SoftCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const IconTile(
                                      icon: AppIcon.sun, color: Ex.clay),
                                  const SizedBox(height: 10),
                                  Text('أذكار الصباح',
                                      style: _ui(14, weight: FontWeight.w600)),
                                  Text('١٢ ذكرًا',
                                      style: _ui(11.5, color: Ex.mist)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SoftCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const IconTile(
                                      icon: AppIcon.beads, color: Ex.gold),
                                  const SizedBox(height: 10),
                                  Text('تسبيح',
                                      style: _ui(14, weight: FontWeight.w600)),
                                  Text('٣٣ · ٣٣ · ٣٤',
                                      style: _ui(11.5, color: Ex.mist)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const IconTile(
                                    icon: AppIcon.bookmark, color: Ex.green),
                                const SizedBox(width: 10),
                                Text('حديث اليوم',
                                    style: _ui(13, weight: FontWeight.w700)),
                                const Spacer(),
                                Text('رياض الصالحين · ١٢',
                                    style: _ui(10.5, color: Ex.mist)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                                'وعن ابن عمر رضي الله عنهما أن رسول الله ﷺ مر على رجل من الأنصار وهو يعظ أخاه في الحياء، فقال: «دعه فإن الحياء من الإيمان»',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: _ui(13.5)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SoftCard(
                        child: Row(
                          children: [
                            const IconTile(
                                icon: AppIcon.moon, color: Ex.greenDeep),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('آية اليوم',
                                      style: _ui(14, weight: FontWeight.w600)),
                                  Text('البقرة · ٢٨٦',
                                      style: _ui(11.5, color: Ex.mist)),
                                ],
                              ),
                            ),
                            AppIconView(AppIcon.next,
                                size: 16, color: Ex.mist),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
        ),
      );
}

// ── audio library ───────────────────────────────────────────────────────────

/// One system for the mark on every card: the tile says whether the reading is
/// on the phone, and nothing else. The style (مرتل / مجود) is a word, the size is
/// a word, and the colour follows the style, so no two cards disagree about what
/// their mark means.
class _Reciter {
  const _Reciter(this.name, this.style, this.sizeGb, this.downloaded);
  final String name;
  final String style;
  final String sizeGb;
  final bool downloaded;

  Color get tint => switch (style) {
        'مجود' => Ex.gold,
        'معلم' => Ex.clay,
        _ => Ex.green,
      };
  AppIcon get mark => downloaded ? AppIcon.check : AppIcon.download;
  String get meta => '$style · $sizeGb غيغابايت · ${downloaded ? "محمّل" : "لم يُنزّل"}';
}

const _reciters = [
  _Reciter('محمد صديق المنشاوي', 'مرتل', '٢٫٣٦', true),
  _Reciter('محمود خليل الحصري', 'مجود', '٢٫٧٧', true),
  _Reciter('مصطفى إسماعيل', 'مرتل', '٣٫٣٧', false),
  _Reciter('عبد الباسط عبد الصمد', 'مرتل', '٢٫٦١', false),
  _Reciter('محمد رفعت', 'مجود', '٢٫٩٤', false),
];

class _AudioLibrary extends StatelessWidget {
  const _AudioLibrary();

  @override
  Widget build(BuildContext context) => DockScaffold(
        dock: const Dock(active: 4),
        child: ListView(
          padding: const EdgeInsets.only(bottom: Ex.dockInset),
              children: [
                SizedBox(
                  height: 190,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ArchHead(height: 190, wash: Ex.greenDeep),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 30, 22, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('الصوتيات', style: _display(32, color: Ex.groundLift)),
                            const SizedBox(height: 4),
                            Text('١٤ قراءة كاملة · ٢٤٦ قارئًا متاحًا',
                                style: _onHead(12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    children: [
                      _Chip('مرتل', selected: true),
                      const SizedBox(width: 8),
                      _Chip('مجود'),
                      const SizedBox(width: 8),
                      _Chip('معلم'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final r in _reciters)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                    child: SoftCard(
                      child: Row(
                        children: [
                          IconTile(icon: r.mark, color: r.tint, size: 46),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.name,
                                    style: _ui(14, weight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(r.meta,
                                    style: _ui(11, color: Ex.mist)),
                              ],
                            ),
                          ),
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: r.tint.withOpacity(0.14),
                              shape: BoxShape.circle,
                            ),
                            child: AppIconView(AppIcon.play,
                                size: 16, color: r.tint, filled: true),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
              ],
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, {this.selected = false});
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Ex.green : Ex.groundLift,
          borderRadius: BorderRadius.circular(18),
          boxShadow: selected
              ? null
              : const [
                  BoxShadow(
                      color: Color(0x10000000),
                      blurRadius: 10,
                      offset: Offset(0, 4))
                ],
        ),
        child: Text(label,
            style: _ui(12.5,
                weight: FontWeight.w600,
                color: selected ? Ex.groundLift : Ex.mist)),
      );
}

// ── hadith search ───────────────────────────────────────────────────────────

const _books = [
  ('صحيح البخاري', '٧٬٥٨٩'),
  ('صحيح مسلم', '٧٬٥٦٣'),
  ('سنن أبي داود', '٥٬٢٧٤'),
  ('سنن الترمذي', '٣٬٩٩٨'),
  ('سنن النسائي', '٥٬٧٦٥'),
  ('سنن ابن ماجه', '٤٬٣٤٣'),
];

const _hits = [
  (
    'صحيح البخاري',
    '١',
    'إنما الأعمالُ بالنياتِ، وإنما لكلِّ امرئٍ ما نوى، فمن كانت هجرتُه إلى اللهِ ورسولِه فهجرتُه إلى اللهِ ورسولِه',
  ),
  (
    'صحيح مسلم',
    '١٩٠٧',
    'إن اللهَ كتب الإحسانَ على كلِّ شيءٍ، فإذا قتلتم فأحسِنوا القِتلةَ، وإذا ذبحتم فأحسِنوا الذِّبحةَ',
  ),
];

class _HadithSearch extends StatelessWidget {
  const _HadithSearch();

  @override
  Widget build(BuildContext context) => DockScaffold(
        dock: const Dock(active: -1),
        child: ListView(
          padding: const EdgeInsets.only(bottom: Ex.dockInset),
              children: [
                SizedBox(
                  height: 178,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ArchHead(height: 178),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('الحديث', style: _display(28, color: Ex.groundLift)),
                            const SizedBox(height: 12),
                            Container(
                              height: 46,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: Ex.groundLift,
                                borderRadius: BorderRadius.circular(23),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Color(0x1F000000),
                                      blurRadius: 16,
                                      offset: Offset(0, 6))
                                ],
                              ),
                              child: Row(
                                children: [
                                  const AppIconView(AppIcon.search,
                                      size: 18, color: Ex.mist),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text('إنما الأعمال بالنيات',
                                        style: _ui(13, color: Ex.ink)),
                                  ),
                                  AppIconView(AppIcon.back,
                                      size: 16, color: Ex.mist),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('٤٬٢١٨ نتيجة',
                              style: _display(26, color: Ex.green)),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text('في ٣٤٬٥٣٢ حديثًا',
                                style: _ui(11.5, color: Ex.mist)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 176,
                        child: GridView.count(
                          crossAxisCount: 3,
                          childAspectRatio: 1.34,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            for (var i = 0; i < _books.length; i++)
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: i == 0 ? Ex.green : Ex.groundLift,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: i == 0
                                      ? null
                                      : const [
                                          BoxShadow(
                                              color: Color(0x10000000),
                                              blurRadius: 10,
                                              offset: Offset(0, 4))
                                        ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_books[i].$2,
                                        maxLines: 1,
                                        style: _display(18,
                                            color: i == 0
                                                ? Ex.groundLift
                                                : Ex.ink)),
                                    const Spacer(),
                                    Text(_books[i].$1,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: _ui(10.5,
                                            color: i == 0
                                                ? Ex.goldLight
                                                : Ex.mist)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (final h in _hits)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SoftCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    IconTile(
                                        icon: AppIcon.mushafOpen,
                                        color: h.$1 == 'صحيح البخاري'
                                            ? Ex.green
                                            : Ex.gold,
                                        size: 26),
                                    const SizedBox(width: 8),
                                    Text(h.$1,
                                        style: _ui(11.5,
                                            weight: FontWeight.w600,
                                            color: Ex.mist)),
                                    const Spacer(),
                                    Text('رقم ${h.$2}',
                                        style: _ui(10.5, color: Ex.mist)),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(h.$3,
                                    style: _ui(14, color: Ex.ink)),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text('الدرر السنية',
                                        style: _ui(11,
                                            weight: FontWeight.w600,
                                            color: Ex.green)),
                                    const SizedBox(width: 4),
                                    AppIconView(AppIcon.next,
                                        size: 12, color: Ex.green),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        alignment: Alignment.center,
                        child: Text('كل النتائج في الكتب الستة',
                            style: _ui(12,
                                weight: FontWeight.w600, color: Ex.green)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],
        ),
      );
}

void main() {
  setUpAll(_loadFonts);

  final now = _Now.at(DateTime.now());

  test('the still carries today, not a fixed date', () {
    final today = wallClock(DateTime.now(), 'Africa/Cairo');
    expect(now.date, contains(arabicDigits(today.day)));
    expect(now.date, contains(formatDateArabic(today).split(' ')[0]));
    expect(now.moment.name, isNotEmpty);
    expect(now.moment.title, contains(now.moment.name));
  });

  final screens = <String, Widget>{
    'home': _Home(now: now),
    'audio': const _AudioLibrary(),
    'hadith': const _HadithSearch(),
  };

  for (final entry in screens.entries) {
    testWidgets('reference screen: ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_frame(entry.value));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/ref_${entry.key}_390.png'));
    });
  }
}
