// The hadith search as screens, in the M3 Expressive reading of the user's palette:
// colour roles filled from green/gold/cream, tonal surfaces instead of the
// gradient, a shape scale used consistently, and one drawn icon family.
// Compositions for judgement — not behind a route yet.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_icons.dart';
import 'package:quran_adhkar_app/core/theme/app_typography.dart';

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

/// The user's colours as M3 roles. Primary is the olive green, secondary the gold,
/// tertiary a pale sage; surfaces are the cream family, tonal and flat.
ThemeData _m3() {
  const primary = Color(0xFF415A36);
  const onPrimary = Color(0xFFF7F3E6);
  const secondary = Color(0xFF9A7A33);
  const tertiary = Color(0xFF6F7F5C);
  const surface = Color(0xFFF6F0E2);
  const onSurface = Color(0xFF1E2418);
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: Color(0xFFDCE6D2),
    onPrimaryContainer: Color(0xFF16200F),
    secondary: secondary,
    onSecondary: onPrimary,
    secondaryContainer: Color(0xFFF3E4BF),
    onSecondaryContainer: Color(0xFF3B2C08),
    tertiary: tertiary,
    onTertiary: onPrimary,
    tertiaryContainer: Color(0xFFE3E9D9),
    onTertiaryContainer: Color(0xFF1B2415),
    error: Color(0xFF8C2F2F),
    onError: onPrimary,
    surface: surface,
    onSurface: onSurface,
    surfaceContainerLowest: Color(0xFFFBF7EC),
    surfaceContainerLow: Color(0xFFF1EADA),
    surfaceContainer: Color(0xFFEAE2CF),
    surfaceContainerHigh: Color(0xFFE3DAC5),
    surfaceContainerHighest: Color(0xFFDBD1BA),
    onSurfaceVariant: Color(0xFF545C48),
    outline: Color(0xFF8C937F),
    outlineVariant: Color(0xFFCBCFBF),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF2B3226),
    onInverseSurface: Color(0xFFF2EFE3),
    inversePrimary: Color(0xFFB4CCA4),
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
  );
  // One display face for titles, one text face for everything else: the type
  // scale is M3's, the faces are chosen per role.
  TextStyle display(double size, {FontWeight weight = FontWeight.w700}) =>
      TextStyle(
          fontFamily: AppTypography.classicArabic,
          fontSize: size,
          height: 1.3,
          fontWeight: weight,
          color: scheme.onSurface);
  TextStyle text(double size,
          {FontWeight weight = FontWeight.w400, Color? color}) =>
      TextStyle(
          fontFamily: AppTypography.arabicUiFontFamily,
          fontSize: size,
          height: 1.6,
          fontWeight: weight,
          color: color ?? scheme.onSurface);
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displaySmall: display(30),
      titleLarge: display(22),
      titleMedium: text(16, weight: FontWeight.w600),
      bodyMedium: text(14),
      bodySmall: text(12, color: scheme.onSurfaceVariant),
      labelSmall: text(11, weight: FontWeight.w600,
          color: scheme.onSurfaceVariant),
    ),
  );
}

Widget _frame(Widget child) => Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _m3(),
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: child,
            ),
          ),
        ),
      ),
    );

/// A pill field, the M3 search shape.
class _Field extends StatelessWidget {
  const _Field({this.query});

  final String? query;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          AppIconView(AppIcon.search, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              query ?? 'ابحث في الكتب الستة',
              style: t.bodyMedium!.copyWith(
                  color: query == null
                      ? scheme.onSurfaceVariant
                      : scheme.onSurface),
            ),
          ),
          if (query != null)
            AppIconView(AppIcon.check, size: 16, color: scheme.primary),
        ],
      ),
    );
  }
}

class _HitRow extends StatelessWidget {
  const _HitRow({
    required this.book,
    required this.number,
    required this.text,
  });

  final String book;
  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('$book · $number',
                    style: t.labelSmall!.copyWith(
                        color: scheme.onSecondaryContainer)),
              ),
              const Spacer(),
              AppIconView(AppIcon.chevron,
                  size: 14, color: scheme.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 8),
          Text(text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.bodyMedium),
        ],
      ),
    );
  }
}

/// Screen one: the way in, as one large tonal card over the shelf.
class _Entry extends StatelessWidget {
  const _Entry();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('الأحاديث', style: t.displaySmall),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: AppIconView(AppIcon.search,
                    size: 20, color: scheme.onPrimary),
              ),
              const SizedBox(height: 14),
              Text('ابحث في الكتب الستة',
                  style: t.titleLarge!.copyWith(fontSize: 24)),
              const SizedBox(height: 4),
              Text('٣٤٬٥٣٢ حديثًا في البخاري ومسلم والسنن الأربعة، بلا إنترنت',
                  style: t.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('الأبواب', style: t.labelSmall),
        const SizedBox(height: 8),
        for (final row in const [
          ('صحيح البخاري', '٧٥٨٩'),
          ('صحيح مسلم', '٧٥٦٣'),
          ('سنن أبي داود', '٥٢٧٤'),
          ('جامع الترمذي', '٣٩٩٨'),
          ('سنن النسائي', '٥٧٦٥'),
          ('سنن ابن ماجه', '٤٣٤٣'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  AppIconView(AppIcon.quran,
                      size: 18, color: scheme.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(row.$1, style: t.titleMedium)),
                  Text('${row.$2} حديثًا', style: t.bodySmall),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Screen two: results as they come, the field at the top and the count under
/// it, rows in tonal cards.
class _Results extends StatelessWidget {
  const _Results();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Field(query: 'النية'),
        const SizedBox(height: 12),
        Row(
          children: [
            Text('٤٢ نتيجة', style: t.labelSmall),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('كل الكتب',
                  style: t.labelSmall!
                      .copyWith(color: scheme.onTertiaryContainer)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final hit in const [
          ('صحيح البخاري', '١', 'إنما الأعمال بالنيات، وإنما لكل امرئ ما نوى، فمن كانت هجرته إلى دنيا يصيبها…'),
          ('صحيح مسلم', '١٩٠٧', 'إنما الأعمال بالنيات، وإنما لكل امرئ ما نوى…'),
          ('جامع الترمذي', '١٦٤٧', 'إنما الأعمال بالنيات، وإنما لكل امرئ ما نوى…'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _HitRow(book: hit.$1, number: hit.$2, text: hit.$3),
          ),
      ],
    );
  }
}

/// Screen three: one hadith, with the three fields and the way to الدرر.
const String _matn =
    'حَدَّثَنَا الْحُمَيْدِيُّ عَبْدُ اللَّهِ بْنُ الزُّبَيْرِ، قَالَ: حَدَّثَنَا سُفْيَانُ، '
    'قَالَ: حَدَّثَنَا يَحْيَى بْنُ سَعِيدٍ الْأَنْصَارِيُّ، قَالَ: أَخْبَرَنِي مُحَمَّدُ بْنُ '
    'إِبْرَاهِيمَ التَّيْمِيُّ، أَنَّهُ سَمِعَ عَلْقَمَةَ بْنَ وَقَّاصٍ اللَّيْثِيَّ، يَقُولُ: '
    'سَمِعْتُ عُمَرَ بْنَ الْخَطَّابِ رَضِيَ اللَّهُ عَنْهُ عَلَى الْمِنْبَرِ، قَالَ: '
    'سَمِعْتُ رَسُولَ اللَّهِ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ، يَقُولُ: «إِنَّمَا الْأَعْمَالُ '
    'بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى، فَمَنْ كَانَتْ هِجْرَتُهُ إِلَى دُنْيَا '
    'يُصِيبُهَا، أَوْ إِلَى امْرَأَةٍ يَنْكِحُهَا، فَهِجْرَتُهُ إِلَى مَا هَاجَرَ إِلَيْهِ».';

class _Detail extends StatelessWidget {
  const _Detail({this.showFields = true});

  /// The screen scrolls: this is the view the user lands on (the hadith, whole) and
  /// the view after one scroll (the three fields and the way out).
  final bool showFields;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    Widget fact(String label, String value, String note) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: t.labelSmall),
                const SizedBox(height: 3),
                Text(value, style: t.titleMedium),
                Text(note, style: t.bodySmall!.copyWith(fontSize: 10.5)),
              ],
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('١',
                  style: TextStyle(
                      fontFamily: AppTypography.classicArabic,
                      fontSize: 17,
                      color: scheme.onSecondaryContainer)),
            ),
            const SizedBox(width: 10),
            Text('صحيح البخاري · الحديث ١', style: t.titleMedium),
          ],
        ),
        const SizedBox(height: 14),
        // A text face, not the mushaf face: a hadith is read as prose, and
        // full tashkeel at body size is work rather than reading.
        Text(
          _matn,
          style: t.bodyMedium!.copyWith(fontSize: 15, height: 2.0),
        ),
        if (showFields) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              fact('الراوي', 'عمر بن الخطاب', 'آخر من سمّاه الإسناد'),
              const SizedBox(width: 10),
              fact('الحكم', '—', 'الكتاب لا ينصّ عليه'),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                AppIconView(AppIcon.search, size: 18, color: scheme.onPrimary),
                const SizedBox(width: 10),
                Text('الحكم والدرجة في الدرر السنية',
                    style: t.titleMedium!.copyWith(color: scheme.onPrimary)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

void main() {
  setUpAll(_loadFonts);

  final screens = {
    'entry': const _Entry(),
    'results': const _Results(),
    'detail_top': const _Detail(showFields: false),
    'detail_bottom': const _Detail(),
  };

  for (final entry in screens.entries) {
    testWidgets('hadith search: ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_frame(entry.value));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/hadith_${entry.key}_390.png'));
    });
  }
}
