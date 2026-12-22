// The visual direction, rendered at a phone's own width so it can be judged
// as a picture rather than from a description.
//
// Run with: flutter test --update-goldens test/mihrab_preview_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/format/arabic_numbers.dart';
import 'package:quran_adhkar_app/core/theme/app_colors.dart';
import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/app_typography.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/core/theme/mihrab.dart';
import 'package:quran_adhkar_app/features/content_filter/presentation/content_filter_screen.dart';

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
    final icons =
        File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('ar'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar')],
      builder: (context, inner) => IslamicBackground(child: inner!),
      home: child,
    );

void main() {
  setUpAll(_loadFonts);

  testWidgets('home head in the mihrab direction', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(
      Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              const MihrabHead(
                eyebrow: 'السبت ٢٢ ديسمبر',
                title: 'القرآن والأذكار',
                subtitle: 'طنطا، الغربية',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 26),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _Time(label: 'الفجر', time: '٥:٢٦'),
                    _Time(label: 'الظهر', time: '١٢:٠٤', active: true),
                    _Time(label: 'العصر', time: '٢:٤٧'),
                    _Time(label: 'المغرب', time: '٥:٠٣'),
                    _Time(label: 'العشاء', time: '٦:٢١'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: Column(
                    children: [
                      const Divider(height: 1, thickness: 0.7),
                      MarginRow(
                          number: '١', label: 'المصحف', trailing: 'صفحة ٥٨٦'),
                      const Divider(height: 1, thickness: 0.7),
                      MarginRow(number: '٢', label: 'الأذكار', trailing: 'الصباح والمساء'),
                      const Divider(height: 1, thickness: 0.7),
                      MarginRow(number: '٣', label: 'الختمة', trailing: '٤٪'),
                      const Divider(height: 1, thickness: 0.7),
                      MarginRow(number: '٤', label: 'حجب المحتوى', trailing: 'شغّال'),
                      const Divider(height: 1, thickness: 0.7),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Text(
                          'آية اليوم',
                          style: AppTypography.ui(11, color: AppColors.mutedGold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await expectLater(find.byType(Scaffold).first,
        matchesGoldenFile('goldens/mihrab_home_390.png'));
  });

  testWidgets('content filter screen in the same direction', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(const ContentFilterScreen()));
    await tester.pumpAndSettle();
    await expectLater(find.byType(Scaffold).first,
        matchesGoldenFile('goldens/mihrab_filter_390.png'));
  });
}

class _Time extends StatelessWidget {
  const _Time({required this.label, required this.time, this.active = false});

  final String label;
  final String time;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final ink = active ? AppColors.deepEmerald : AppColors.textSecondary;
    return Column(
      children: [
        Text(arabicDigits(time),
            style: AppTypography.ui(active ? 17 : 15,
                weight: active ? FontWeight.w600 : FontWeight.w400, color: ink)),
        const SizedBox(height: 4),
        Text(label, style: AppTypography.ui(10.5, color: ink.withOpacity(0.85))),
        const SizedBox(height: 4),
        Container(
          width: active ? 18 : 4,
          height: 2,
          color: active ? AppColors.mutedGold : Colors.transparent,
        ),
      ],
    );
  }
}
