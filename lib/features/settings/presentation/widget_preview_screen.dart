import 'package:flutter/material.dart';

/// A rendering of the home-screen widget at its real size, so the card can be
/// judged before it is on a phone. It mirrors android/app/src/main/res/layout
/// /adhkar_widget.xml: same gradient, same paddings, same type sizes.
class WidgetPreviewScreen extends StatelessWidget {
  const WidgetPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE9E7DF),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 250,
              height: 176,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xE614473A), Color(0xE607131C)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0x99C5A46D)),
              ),
              child: const Directionality(
                textDirection: TextDirection.rtl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('العصر ٢:٣٧ م',
                        style: TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFFD4BC8E))),
                    SizedBox(height: 8),
                    Text('فَاذْكُرُونِي أَذْكُرْكُمْ',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'ScheherazadeNew',
                            fontSize: 19,
                            color: Color(0xFFEFEBE0))),
                    Text('البقرة ١٥٢',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: 11,
                            color: Color(0xFFD4BC8E))),
                    SizedBox(height: 6),
                    Text('ورد القرآن — ٢١ صفحة',
                        style: TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFF7F4EC))),
                    SizedBox(height: 4),
                    Text('سلسلة الورد: ٧ أيام',
                        style: TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: 11,
                            color: Color(0xFFB8BFA0))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text('معاينة الويدجت · بيانات مثال',
                style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: 12,
                    color: Color(0xFF6B6B62))),
          ],
        ),
      ),
    );
  }
}

class PrayerWidgetPreviewScreen extends StatelessWidget {
  const PrayerWidgetPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
    const times = [
      '\u2066٥:١٦\u2069 ص',
      '\u2066١١:٥١\u2069 ص',
      '\u2066٢:٣٨\u2069 م',
      '\u2066٤:٥٦\u2069 م',
      '\u2066٦:١٩\u2069 م'
    ];
    return Scaffold(
      backgroundColor: const Color(0xFFE9E7DF),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 300,
            constraints: const BoxConstraints(minHeight: 118),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xE614473A), Color(0xE607131C)]),
              border: Border.all(color: const Color(0x99C5A46D)),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('مواقيت الصلاة · القاهرة',
                        style:
                            TextStyle(color: Color(0xFFF5EFE1), fontSize: 14)),
                    const SizedBox(height: 6),
                    Row(children: [
                      for (var i = 0; i < names.length; i++)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            decoration: BoxDecoration(
                                color: i == 2
                                    ? const Color(0x36D4BC8E)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8)),
                            child: Text('${names[i]}\n${times[i]}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: i == 2
                                        ? const Color(0xFFEDCB8C)
                                        : const Color(0xFFF5EFE1),
                                    fontSize: 10)),
                          ),
                        )
                    ]),
                    const SizedBox(height: 5),
                    Text('القادمة: العصر ${times[2]}',
                        style: const TextStyle(
                            color: Color(0xFFEDCB8C), fontSize: 11)),
                  ]),
            ),
          ),
          const SizedBox(height: 18),
          const Text('معاينة الويدجت · بيانات مثال',
              style: TextStyle(fontSize: 12, color: Color(0xFF6B6B62))),
        ]),
      ),
    );
  }
}
