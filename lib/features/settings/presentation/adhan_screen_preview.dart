import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Sample view of the native Android prayer alarm screen. It never plays audio.
class AdhanScreenPreview extends StatelessWidget {
  const AdhanScreenPreview({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
        backgroundColor: const Color(0xff101f20),
        body: Container(
          decoration: const BoxDecoration(
              gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff183c31), Color(0xff0a131a)],
          )),
          alignment: Alignment.center,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
            child: Column(children: [
              const Text('الأحد · ١٨ رجب ١٤٤٨ هـ',
                  style: TextStyle(fontSize: 14, color: Color(0xffb5b9a0))),
              const SizedBox(height: 16),
              SizedBox(
                width: 280,
                height: 340,
                child: CustomPaint(
                  painter: const _ArchPainter(),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: const [
                        SizedBox.square(
                            dimension: 72,
                            child: CustomPaint(painter: _MinaretPainter())),
                        SizedBox(height: 14),
                        Text('حان وقت الصلاة',
                            style: TextStyle(
                                fontSize: 15, color: Color(0xffe7cb94))),
                        Text('صلاة المغرب',
                            style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 42,
                                color: Color(0xfffff6e3),
                                fontWeight: FontWeight.bold)),
                        Text('\u2066٥:٠٤\u2069 م',
                            style: TextStyle(
                                fontSize: 22, color: Color(0xffe7cb94))),
                        SizedBox(height: 28),
                      ]),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: const Color(0x14fff6e3),
                    borderRadius: BorderRadius.circular(20)),
                // The last words of the dua carry their own space above them:
                // «وَعَدْتَهُ» sits under a line whose descenders reach into its
                // harakat, and no leading inside one paragraph can separate two
                // lines from each other.
                child: Column(children: [
                  Text(
                      'اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلاَةِ الْقَائِمَةِ، آتِ مُحَمَّداً الْوَسِيلَةَ وَالْفَضِيلَةَ،',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 17,
                          height: 2.0,
                          color: Color(0xfffff6e3))),
                  const SizedBox(height: 10),
                  Text('وَابْعَثْهُ مَقَامًا مَحمُوداً الَّذِي وَعَدْتَهُ',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 17,
                          height: 2.0,
                          color: Color(0xfffff6e3))),
                ]),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xffe7cb94),
                        foregroundColor: const Color(0xff17251e)),
                    child: const Text('إيقاف الأذان',
                        style: TextStyle(fontSize: 17))),
              ),
              const SizedBox(height: 6),
              TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                      foregroundColor: const Color(0xffb5b9a0)),
                  child: const Text('إغلاق الشاشة والأذان يكمل',
                      style: TextStyle(fontSize: 14))),
              const Text('معاينة · وقت مثال',
                  style: TextStyle(color: Color(0xffb5b9a0), fontSize: 12)),
            ]),
          ),
        ),
      ),
    );
}

class _ArchPainter extends CustomPainter {
  const _ArchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 280, size.height / 340);
    final arch = Path()
      ..moveTo(6, 334)
      ..lineTo(6, 150)
      ..cubicTo(6, 78, 72, 48, 140, 6)
      ..cubicTo(208, 48, 274, 78, 274, 150)
      ..lineTo(274, 334)
      ..close();
    canvas.drawPath(arch, Paint()..color = const Color(0x12fff6e3));
    canvas.drawPath(
        arch,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x99e7cb94));
  }

  @override
  bool shouldRepaint(_ArchPainter oldDelegate) => false;
}

/// Mirrors the native adhan_minaret vector, with the app's rounded gold lines.
class _MinaretPainter extends CustomPainter {
  const _MinaretPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 76, size.height / 76);
    final gold = Paint()
      ..color = const Color(0xffe7cb94)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawCircle(
        const Offset(38, 38),
        35,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0x64e7cb94));
    final path = Path()
      ..moveTo(16, 56)
      ..lineTo(60, 56)
      ..moveTo(19, 56)
      ..lineTo(19, 32)
      ..lineTo(29, 32)
      ..lineTo(29, 56)
      ..moveTo(17, 32)
      ..lineTo(31, 32)
      ..moveTo(20, 32)
      ..lineTo(20, 28)
      ..cubicTo(20, 24, 24, 21, 24, 18)
      ..cubicTo(24, 21, 28, 24, 28, 28)
      ..lineTo(28, 32)
      ..moveTo(24, 40)
      ..lineTo(24, 44)
      ..moveTo(32, 56)
      ..lineTo(32, 43)
      ..lineTo(58, 43)
      ..lineTo(58, 56)
      ..moveTo(30, 43)
      ..lineTo(60, 43)
      ..moveTo(33, 43)
      ..cubicTo(33, 36, 38, 33, 45, 28)
      ..cubicTo(52, 33, 57, 36, 57, 43)
      ..moveTo(42, 56)
      ..lineTo(42, 51)
      ..quadraticBezierTo(45, 46, 48, 51)
      ..lineTo(48, 56)
      ..moveTo(49, 23)
      ..quadraticBezierTo(54, 26, 57, 22)
      ..quadraticBezierTo(56, 28, 51, 27)
      ..quadraticBezierTo(48, 26, 49, 23);
    canvas.drawPath(path, gold);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MinaretPainter oldDelegate) => false;
}
