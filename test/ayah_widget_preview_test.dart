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


enum _WIcon { prev, next, listen, tafsir, read, later }

class _WIconPainter extends CustomPainter {
  _WIconPainter(this.icon, this.color);
  final _WIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    switch (icon) {
      case _WIcon.prev:
        canvas.drawPath(_poly([[9, 5], [16, 12], [9, 19]]), paint);
        break;
      case _WIcon.next:
        canvas.drawPath(_poly([[15, 5], [8, 12], [15, 19]]), paint);
        break;
      case _WIcon.listen:
        final band = Path()
          ..moveTo(5.2, 15.4)
          ..quadraticBezierTo(5.2, 5.6, 12, 5.6)
          ..quadraticBezierTo(18.8, 5.6, 18.8, 15.4);
        canvas.drawPath(band, paint);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(3.6, 13.4, 3.6, 6.2), const Radius.circular(1.8)),
            paint);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(16.8, 13.4, 3.6, 6.2), const Radius.circular(1.8)),
            paint);
        break;
      case _WIcon.tafsir:
        // The app's own open-book mark, the same one الأقسام uses.
        final book = Path()
          ..moveTo(12, 7.4)
          ..cubicTo(10, 5.9, 7.5, 5.5, 4.6, 5.7)
          ..lineTo(4.6, 17.4)
          ..cubicTo(7.5, 17.2, 10, 17.6, 12, 18.9)
          ..cubicTo(14, 17.6, 16.5, 17.2, 19.4, 17.4)
          ..lineTo(19.4, 5.7)
          ..cubicTo(16.5, 5.5, 14, 5.9, 12, 7.4)
          ..moveTo(12, 7.4)
          ..lineTo(12, 18.9);
        canvas.drawPath(book, paint);
        break;
      case _WIcon.read:
        canvas.drawPath(_poly([[5, 13], [9.5, 17.5], [19, 7]]), paint);
        break;
      case _WIcon.later:
        canvas.drawCircle(const Offset(12, 12), 7.5, paint);
        canvas.drawPath(_poly([[12, 8], [12, 12.5], [15.5, 14.5]]), paint);
        break;
    }
    canvas.restore();
  }

  Path _poly(List<List<double>> points) {
    final path = Path()..moveTo(points.first[0], points.first[1]);
    for (final p in points.skip(1)) {
      path.lineTo(p[0], p[1]);
    }
    return path;
  }

  @override
  bool shouldRepaint(_WIconPainter old) => old.icon != icon || old.color != color;
}

Widget _iconChip(_WIcon icon, {bool done = false}) => Container(
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: done ? _green : const Color(0xFFF1F4EA),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: done ? _green : _green.withOpacity(0.3)),
      ),
      child: Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CustomPaint(
            painter: _WIconPainter(icon, done ? _cream : _green),
          ),
        ),
      ),
    );

/// One chip. Every chip is 32 high and shares the same corner radius; the two
/// arrows are compact squares holding only the chevron.
Widget _chip(String label, {bool arrow = false, bool wide = false}) => Container(
      height: 36,
      width: arrow ? 36 : null,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: arrow ? null : EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4EA),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _green.withOpacity(0.3)),
      ),
      child: Center(
        child: Text(label,
            maxLines: 1,
            style: TextStyle(
                fontFamily: 'ScheherazadeNew',
                fontSize: arrow ? 14 : 9,
                color: _green)),
      ),
    );

Widget _ayahWidget({
  required double width,
  required double height,
  required double fontSize,
  bool showRead = true,
  bool showTafsir = true,
  bool showLater = true,
  bool showListen = true,
  bool read = false,
}) {
  return _frame(
    width: width,
    height: height,
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
    child: Column(
      children: [
        Expanded(
          child: Column(
            children: [
              const Spacer(flex: 2),
              Text(
                'وَقُل رَّبِّ زِدْنِي عِلْمًا',
                textAlign: TextAlign.center,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: 'ScheherazadeNew',
                    fontSize: fontSize,
                    height: 1.4,
                    color: _ink),
              ),
              SizedBox(height: height < 160 ? 4 : 8),
              Text('طه ١١٤',
                  style: TextStyle(
                      fontFamily: 'ScheherazadeNew', fontSize: 11, color: _gold)),
              const Spacer(flex: 1),
            ],
          ),
        ),
        Container(
            width: 18,
            height: 1,
            margin: const EdgeInsets.only(top: 4, bottom: 6),
            color: _gold.withOpacity(0.25)),
        Row(
          children: [
            Expanded(child: _iconChip(_WIcon.next)),
            if (showLater) Expanded(child: _iconChip(_WIcon.later)),
            if (showRead) Expanded(child: _iconChip(_WIcon.read, done: read)),
            if (showTafsir) Expanded(child: _iconChip(_WIcon.tafsir)),
            if (showListen) Expanded(child: _iconChip(_WIcon.listen)),
            Expanded(child: _iconChip(_WIcon.prev)),
          ],
        ),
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

  testWidgets('ayah widget 4x2', (t) => shoot(t, 'ayah_widget_4x2',
      _ayahWidget(width: 264, height: 150, fontSize: 16)));
  testWidgets('ayah widget 4x4', (t) => shoot(t, 'ayah_widget_4x4',
      _ayahWidget(width: 264, height: 300, fontSize: 24, read: true)));
  testWidgets('ayah widget 2x2', (t) => shoot(t, 'ayah_widget_2x2',
      _ayahWidget(width: 124, height: 124, fontSize: 11, showRead: false, showTafsir: false, showLater: false, showListen: false)));
  testWidgets('dhikr widget 3x3', (t) => shoot(t, 'dhikr_widget_3x3', _dhikrWidget(width: 190, height: 190)));
  testWidgets('dhikr widget 2x2', (t) => shoot(t, 'dhikr_widget_2x2', _dhikrWidget(width: 124, height: 124, ring: 80, count: 17, compact: true)));
}
