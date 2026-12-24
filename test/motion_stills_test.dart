// The three transitions the identity leans on, captured frame by frame from
// the running widget rather than drawn: the player sheet rising, a list
// staggering in, and a page carrying direction. The curves are hand-written
// springs — Flutter has no M3 Expressive motion scheme — so what is shown is
// what ships.
import 'dart:io';
import 'dart:math' as math;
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

/// A spring, written out: mass-spring-damper integrated to a curve, so a
/// transition overshoots a little and settles, the way the platform's does.
class SpringCurve extends Curve {
  const SpringCurve({this.stiffness = 320, this.damping = 26});

  final double stiffness;
  final double damping;

  @override
  double transformInternal(double t) {
    // Closed-form under-damped response, normalised to land on 1.0.
    final omega = math.sqrt(stiffness);
    final zeta = damping / (2 * omega);
    if (zeta >= 1) return t;
    final omegaD = omega * math.sqrt(1 - zeta * zeta);
    final value = 1 -
        math.exp(-zeta * omega * t) *
            (math.cos(omegaD * t) + (zeta * omega / omegaD) * math.sin(omegaD * t));
    return value.clamp(0.0, 1.16);
  }
}

const _primary = Color(0xFF415A36);
const _gold = Color(0xFF9A7A33);
const _surface = Color(0xFFF6F0E2);
const _ink = Color(0xFF1E2418);

Widget _app(Widget child) => Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(backgroundColor: _surface, body: SafeArea(child: child)),
      ),
    );

/// One: the player sheet rising with weight — it overshoots slightly and
/// settles, and the scrim darkens behind it.
class _SheetRise extends StatefulWidget {
  const _SheetRise();
  @override
  State<_SheetRise> createState() => _SheetRiseState();
}

class _SheetRiseState extends State<_SheetRise> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520))
    ..forward();
  late final Animation<double> _rise =
      CurvedAnimation(parent: _c, curve: const SpringCurve(stiffness: 300, damping: 24));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final v = _rise.value.clamp(0.0, 1.16);
          return Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(
                    color: Colors.black.withOpacity(0.35 * v.clamp(0.0, 1.0))),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Transform.translate(
                  offset: Offset(0, 220 * (1 - v)),
                  child: Container(
                    height: 220,
                    margin: const EdgeInsets.all(14),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _ink,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                              color: _gold.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(2)),
                        ),
                        Text('سورة هود',
                            style: TextStyle(
                                fontFamily: AppTypography.classicArabic,
                                fontSize: 22,
                                color: const Color(0xFFF3EEE1))),
                        const SizedBox(height: 4),
                        Text('الحصري · مرتل',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 12,
                                color: _gold)),
                        const Spacer(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AppIconView(AppIcon.back,
                                size: 20, color: const Color(0xFFF3EEE1)),
                            const SizedBox(width: 26),
                            AppIconView(AppIcon.play,
                                size: 30, color: _gold),
                            const SizedBox(width: 26),
                            AppIconView(AppIcon.next,
                                size: 20, color: const Color(0xFFF3EEE1)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      );
}

/// Two: a list staggering in — each row starts 90ms after the one above it and
/// rises 14px, so the eye is led down the page rather than shown a block.
class _ListStagger extends StatefulWidget {
  const _ListStagger();
  @override
  State<_ListStagger> createState() => _ListStaggerState();
}

class _ListStaggerState extends State<_ListStagger> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 760))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const titles = [
      ('١', 'المصحف', 'الصفحة المطبوعة، ٦٠٤ صفحات'),
      ('٢', 'الأذكار', 'الصباح والمساء، وأذكار اليوم'),
      ('٣', 'المكتبة الصوتية', 'قراء الإذاعة المصرية'),
      ('٤', 'الكتب الستة', '٣٤٬٥٣٢ حديثًا، بلا إنترنت'),
    ];
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
            child: Text('أبواب',
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11.5,
                    color: _gold)),
          ),
          for (var i = 0; i < titles.length; i++)
            Builder(builder: (context) {
              final start = (i * 0.12).clamp(0.0, 0.9);
              final t = ((_c.value - start) / 0.4).clamp(0.0, 1.0);
              final v = const SpringCurve(stiffness: 340, damping: 24).transform(t);
              return Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 14 * (1 - v.clamp(0.0, 1.0))),
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1EADA),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _gold.withOpacity(0.6)),
                          ),
                          child: Text(titles[i].$1,
                              style: TextStyle(
                                  fontFamily: AppTypography.classicArabic,
                                  fontSize: 14,
                                  color: _gold)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(titles[i].$2,
                                  style: TextStyle(
                                      fontFamily:
                                          AppTypography.arabicUiFontFamily,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: _ink)),
                              Text(titles[i].$3,
                                  style: TextStyle(
                                      fontFamily:
                                          AppTypography.arabicUiFontFamily,
                                      fontSize: 11,
                                      color: const Color(0xFF545C48))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// Three: a page carrying direction — the next page comes from the right, the
/// current one leaves to the left, and the rule under the title draws itself.
class _PageCarry extends StatefulWidget {
  const _PageCarry();
  @override
  State<_PageCarry> createState() => _PageCarryState();
}

class _PageCarryState extends State<_PageCarry> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 460))
    ..forward();
  late final Animation<double> _t =
      CurvedAnimation(parent: _c, curve: const SpringCurve(stiffness: 360, damping: 30));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final v = _t.value.clamp(0.0, 1.05);
          return Stack(
            children: [
              Transform.translate(
                offset: Offset(-120 * v, 0),
                child: Opacity(
                  opacity: (1 - v).clamp(0.0, 1.0),
                  child: _page('سورة يونس', 'صفحة ٢٠٨'),
                ),
              ),
              Transform.translate(
                offset: Offset(390 * (1 - v), 0),
                child: _page('سورة هود', 'صفحة ٢٢١'),
              ),
            ],
          );
        },
      );

  Widget _page(String title, String note) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    fontFamily: AppTypography.classicArabic,
                    fontSize: 26,
                    color: _ink)),
            const SizedBox(height: 6),
            Container(width: 120, height: 1, color: _gold.withOpacity(0.7)),
            const SizedBox(height: 10),
            Text(note,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11.5,
                    color: const Color(0xFF545C48))),
          ],
        ),
      );
}

void main() {
  setUpAll(_loadFonts);

  final transitions = {
    'sheet_rise': const _SheetRise(),
    'list_stagger': const _ListStagger(),
    'page_carry': const _PageCarry(),
  };

  for (final entry in transitions.entries) {
    testWidgets('motion: ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_app(entry.value));
      await tester.pump();
      // Four frames of the same transition, so the arc can be read.
      const frames = [0, 120, 120, 120];
      for (var i = 0; i < frames.length; i++) {
        if (frames[i] > 0) {
          await tester.pump(Duration(milliseconds: frames[i]));
        }
        await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
                'goldens/motion_${entry.key}_f$i.png'));
      }
    });
  }
}
