import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Design previews of the two home-screen widgets, drawn at the sizes a phone
/// actually gives them. They mirror res/layout/ayah_widget.xml and
/// res/layout/dhikr_widget.xml value for value so the shape can be judged
/// without an emulator. These are previews, not screenshots of the app.
const _cream = Color(0xFFFDFBF3);
const _ink = Color(0xFF23261E);
const _gold = Color(0xFFA8842C);
const _green = Color(0xFF415A36);

Widget _frame({required double width, required double height, required Widget child, EdgeInsets? padding}) {
  return Container(
    width: width,
    height: height,
    padding: padding ?? const EdgeInsets.fromLTRB(14, 12, 14, 10),
    decoration: BoxDecoration(
      color: _cream,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: _gold.withOpacity(0.33)),
    ),
    child: child,
  );
}

Widget _ayahWidget({required double width, required double height, required double fontSize, bool compact = false}) {
  return _frame(
    width: width,
    height: height,
    padding: EdgeInsets.fromLTRB(14, compact ? 8 : 12, 14, compact ? 6 : 10),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: Center(
            child: Text(
              'وَقُل رَّبِّ زِدْنِي عِلْمًا',
              textAlign: TextAlign.center,
              maxLines: compact ? 2 : 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontFamily: 'ScheherazadeNew', fontSize: fontSize, height: 1.55, color: _ink),
            ),
          ),
        ),
        Container(width: 18, height: 1, color: _gold.withOpacity(0.4)),
        SizedBox(height: compact ? 3 : 5),
        Text('طه ١١٤',
            style: TextStyle(fontFamily: 'ScheherazadeNew', fontSize: compact ? 10 : 11, color: _gold)),
      ],
    ),
  );
}

Widget _dhikrWidget({required double width, required double height, double ring = 112, double count = 28, bool compact = false}) {
  return _frame(
    width: width,
    height: height,
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text('أَسْتَغْفِرُ اللَّهَ',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: 'ScheherazadeNew', fontSize: 15, height: 1.35, color: _ink)),
            ),
            if (!compact)
              Text('من الأول',
                  style: TextStyle(
                      fontFamily: 'ScheherazadeNew', fontSize: 11, color: _green)),
          ],
        ),
        Expanded(
          child: Center(
            child: SizedBox(
              width: ring,
              height: ring,
              child: CustomPaint(
                painter: _RingPainter(progress: 0.06),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('٦',
                          style: TextStyle(
                              fontFamily: 'ScheherazadeNew',
                              fontSize: count,
                              fontWeight: FontWeight.w700,
                              color: _ink)),
                      Text('من ١٠٠',
                          style: TextStyle(
                              fontFamily: 'ScheherazadeNew',
                              fontSize: compact ? 9 : 11,
                              height: 1.0,
                              color: const Color(0xFF6B6355))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    const gap = 26 * math.pi / 180;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (math.min(size.width, size.height) - stroke) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    const start = -math.pi / 2;
    final sweep = math.max(2 * math.pi * progress, 10 * math.pi / 180);
    canvas.drawArc(rect, start, sweep, false, paint..color = _gold);
    canvas.drawArc(rect, start + sweep + gap, 2 * math.pi - sweep - gap, false,
        paint..color = _gold.withOpacity(0.33));
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('ScheherazadeNew', ['assets/fonts/ScheherazadeNew-Regular.ttf']);
  });

  Future<void> shoot(WidgetTester tester, String name, Widget child) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: ColoredBox(
          key: const Key('root'),
          color: const Color(0xFF6E7A6B),
          child: Center(child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(find.byKey(const Key('root')), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('ayah widget 4x2', (t) => shoot(t, 'ayah_widget_4x2', _ayahWidget(width: 264, height: 134, fontSize: 19)));
  testWidgets('ayah widget 4x1', (t) => shoot(t, 'ayah_widget_4x1', _ayahWidget(width: 264, height: 64, fontSize: 15, compact: true)));
  testWidgets('ayah widget 2x2', (t) => shoot(t, 'ayah_widget_2x2', _ayahWidget(width: 124, height: 124, fontSize: 15)));
  testWidgets('dhikr widget 3x3', (t) => shoot(t, 'dhikr_widget_3x3', _dhikrWidget(width: 190, height: 190)));
  testWidgets('dhikr widget 2x2', (t) => shoot(t, 'dhikr_widget_2x2', _dhikrWidget(width: 124, height: 124, ring: 80, count: 17, compact: true)));
}
