// المحراب: the proposed identity on three screens, at a phone's width, so the
// difference from what ships can be seen rather than described. These are
// compositions, not the app rewired: nothing here is behind a route yet.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_icons.dart';
import 'package:quran_adhkar_app/core/theme/app_typography.dart';
import 'package:quran_adhkar_app/core/theme/mihrab.dart';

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
  await _loadFont('ScheherazadeNew', ['assets/fonts/ScheherazadeNew-Regular.ttf']);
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

Widget _screen(Widget child, Color ground) => Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: ground,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: child,
            ),
          ),
        ),
      ),
    );

/// Home, as an index on ink: a title with its rule, a resumption line with a
/// medallion, then rows. No card, no gradient, no centred stack.
class _HomeAfter extends StatelessWidget {
  const _HomeAfter();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: TitleRule(
                    title: 'مدكر',
                    subtitle: 'الخميس ٢٤ ديسمبر · ٤ رجب ١٤٤٨'),
              ),
              Medallion(text: '٣', size: 30),
            ],
          ),
          const SizedBox(height: Mihrab.gapLarge),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Mihrab.inkLift,
              borderRadius: BorderRadius.circular(Mihrab.rCard),
              border: Border.all(color: Mihrab.gold.withOpacity(0.25)),
            ),
            child: Row(
              children: [
                AppIconView(AppIcon.play, size: 16, color: Mihrab.gold),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('هود · من الآية ٦ إلى ٣٢',
                          style: Mihrab.body.copyWith(
                              fontWeight: FontWeight.w600)),
                      Text('بقي ٤٢ دقيقة · الحصري',
                          style: Mihrab.micro),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Mihrab.gapLarge),
          Text('أبواب', style: Mihrab.label.copyWith(color: Mihrab.gold)),
          const SizedBox(height: 4),
          const IndexRow(
              medallion: '١',
              title: 'المصحف',
              note: 'الصفحة المطبوعة، ٦٠٤ صفحات'),
          const IndexRow(
              medallion: '٢',
              title: 'الأذكار',
              note: 'الصباح والمساء، وأذكار اليوم'),
          const IndexRow(
              medallion: '٣',
              title: 'المكتبة الصوتية',
              note: 'قراء الإذاعة المصرية، مرتل ومجوّد'),
          const IndexRow(
              medallion: '٤',
              title: 'الكتب الستة',
              note: '٣٤٬٥٣٢ حديثًا، بلا إنترنت',
              last: true),
          const Spacer(),
          Row(
            children: [
              Container(width: 1, height: 30, color: Mihrab.gold.withOpacity(0.3)),
              const SizedBox(width: 10),
              Text('٥٨ يومًا على الورد', style: Mihrab.micro),
            ],
          ),
        ],
      );
}

/// Adhkar, as a reading page on paper: left-aligned title and rule, the dhikr
/// in the display face at reading size, its count as a medallion, no card.
class _AdhkarAfter extends StatelessWidget {
  const _AdhkarAfter();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TitleRule(
              title: 'أذكار المساء',
              subtitle: 'من أذكار النبي ﷺ، بلا زيادة',
              onInk: false),
          const SizedBox(height: Mihrab.gapLarge),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ، اللَّهُ لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ، لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ…',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: AppTypography.classicArabic,
                      fontSize: 21,
                      height: 2.0,
                      color: Mihrab.ink),
                ),
              ),
              const SizedBox(width: 12),
              Medallion(text: '٣', size: 40, color: Mihrab.goldDim),
            ],
          ),
          const SizedBox(height: Mihrab.gap),
          Container(height: 1, color: Mihrab.paperRule),
          const SizedBox(height: Mihrab.gap),
          Text('التخريج', style: Mihrab.micro.copyWith(color: Mihrab.goldDim)),
          const SizedBox(height: 4),
          Text('رواه البخاري ومسلم، واللفظ له.',
              style: Mihrab.label.copyWith(color: const Color(0xFF5C6650))),
          const Spacer(),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Mihrab.ink,
                  borderRadius: BorderRadius.circular(Mihrab.rMark),
                ),
                child: Text('التالى', style: Mihrab.label.copyWith(color: Mihrab.cream)),
              ),
              const SizedBox(width: 10),
              Text('٣ من ٢٤', style: Mihrab.micro.copyWith(color: Mihrab.goldDim)),
            ],
          ),
        ],
      );
}

/// The audio shelf as a directory on ink: chips as marks, then rows with round
/// portraits and a play at the end.
class _AudioAfter extends StatelessWidget {
  const _AudioAfter();

  static const _names = [
    'محمود خليل الحصري',
    'محمد صديق المنشاوي',
    'مصطفى إسماعيل',
    'محمد رفعت',
    'محمد الطبلاوي',
    'أحمد نعينع',
  ];

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TitleRule(
              title: 'المكتبة الصوتية',
              subtitle: '٢٤٦ قارئًا · ٣٠٢ نسخة متلاوة'),
          const SizedBox(height: Mihrab.gap),
          Row(
            children: [
              _Chip(label: 'الرعيل الأول', selected: true),
              const SizedBox(width: 8),
              _Chip(label: 'كبار القراء'),
              const SizedBox(width: 8),
              _Chip(label: 'الجميع'),
            ],
          ),
          const SizedBox(height: Mihrab.gap),
          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Mihrab.rMark),
              border: Border.all(color: Mihrab.gold.withOpacity(0.25)),
            ),
            child: Row(
              children: [
                AppIconView(AppIcon.search, size: 14, color: Mihrab.mist),
                const SizedBox(width: 8),
                Text('دوّر على قارئ', style: Mihrab.micro),
              ],
            ),
          ),
          const SizedBox(height: Mihrab.gapLarge),
          for (var i = 0; i < _names.length; i++)
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [Color(0xFF33503A), Color(0xFF1F3128)],
                            ),
                          ),
                          child: Text(
                            _names[i].split(' ').last,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontFamily: AppTypography.classicArabic,
                                fontSize: 13,
                                color: Mihrab.gold.withOpacity(0.9)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_names[i], style: Mihrab.body.copyWith(
                                fontWeight: FontWeight.w600)),
                            Text('مرتل · ٦ نسخ', style: Mihrab.micro),
                          ],
                        ),
                      ),
                      AppIconView(AppIcon.play, size: 15, color: Mihrab.gold),
                    ],
                  ),
                ),
                if (i < _names.length - 1)
                  Container(height: 1, color: Mihrab.gold.withOpacity(0.16)),
              ],
            ),
        ],
      );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, this.selected = false});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? Mihrab.gold : Colors.transparent,
          borderRadius: BorderRadius.circular(Mihrab.rMark),
          border: Border.all(
              color: selected ? Mihrab.gold : Mihrab.gold.withOpacity(0.3)),
        ),
        child: Text(label,
            style: Mihrab.micro.copyWith(
                color: selected ? Mihrab.ink : Mihrab.mist,
                fontWeight: FontWeight.w600)),
      );
}

void main() {
  setUpAll(_loadFonts);

  final screens = {
    'home': (const _HomeAfter(), Mihrab.ink),
    'adhkar': (const _AdhkarAfter(), Mihrab.paper),
    'audio': (const _AudioAfter(), Mihrab.ink),
  };

  for (final entry in screens.entries) {
    testWidgets('after: ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen(entry.value.$1, entry.value.$2));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/identity_${entry.key}_after_390.png'));
    });
  }
}
