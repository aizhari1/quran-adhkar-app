import 'package:flutter/material.dart';

/// Sample view of the native Android prayer alarm screen. It never plays audio.
class AdhanScreenPreview extends StatelessWidget {
  const AdhanScreenPreview({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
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
            padding: const EdgeInsets.all(24),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const SizedBox.square(
                  dimension: 76,
                  child: CustomPaint(painter: _MinaretPainter())),
              const SizedBox(height: 16),
              const Text('حان وقت الصلاة',
                  style: TextStyle(fontSize: 15, color: Color(0xffe7cb94))),
              const SizedBox(height: 4),
              const Text('صلاة المغرب',
                  style: TextStyle(
                      fontSize: 36,
                      color: Color(0xfffff6e3),
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              const Text('\u2066٤:٥٦\u2069 م',
                  style: TextStyle(fontSize: 22, color: Color(0xffe7cb94))),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xffe7cb94),
                        foregroundColor: const Color(0xff17251e)),
                    child: const Text('إيقاف الأذان',
                        style: TextStyle(fontSize: 16))),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                    onPressed: () {},
                    style: TextButton.styleFrom(
                        foregroundColor: const Color(0xffe7cb94)),
                    child: const Text('إغلاق الشاشة',
                        style: TextStyle(fontSize: 15))),
              ),
              const Text('إغلاق الشاشة لا يوقف الأذان',
                  style: TextStyle(color: Color(0xffb5b9a0), fontSize: 12)),
              const SizedBox(height: 18),
              const Text('معاينة · وقت مثال',
                  style: TextStyle(color: Color(0xffb5b9a0), fontSize: 12)),
            ]),
          ),
        ),
      );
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
