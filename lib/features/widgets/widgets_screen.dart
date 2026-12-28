import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Every home-screen widget the app has, each added from here in one press
/// instead of being hunted for in the launcher's own list.
class WidgetsScreen extends StatelessWidget {
  const WidgetsScreen({super.key});

  static const _widgets = [
    ('DhikrRingWidgetProvider', 'المسبحة', 'حلقة وعدّاد، تسبّح من على الشاشة'),
    ('DhikrWidgetProvider', 'المسبحة — كارت', 'الذكر والهدف وزرار التصفير'),
    ('AyahWidgetProvider', 'آية من القرآن', 'آية وتقلّب بينها'),
    ('PrayerTimesWidgetProvider', 'مواقيت الصلاة', 'الصلوات والصلاة الجاية'),
    ('ArcWidgetProvider', 'قوس الأسبوع والمواقيت', 'اليوم ومواقيته'),
    ('DayWidgetProvider', 'اليوم والتاريخ', 'الهجري والميلادي'),
    ('WirdWidgetProvider', 'ورد القرآن والأذكار', 'وردك قدامك'),
  ];

  Future<void> _add(BuildContext context, String provider) async {
    var asked = false;
    try {
      asked = await const MethodChannel('athkar/dhikr_widget')
              .invokeMethod<bool>('pin', {'name': provider}) ??
          false;
    } catch (_) {}
    if (asked || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('الموبايل مش بيسمح بالإضافة من هنا. دوس مطوّل على '
            'الشاشة الرئيسية ← الأدوات (Widgets) ← مدكر.')));
  }

  @override
  Widget build(BuildContext context) {
    TextStyle style(double size, Color color, [FontWeight? weight]) =>
        TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: size,
            height: 1.6,
            fontWeight: weight,
            color: color);
    return Scaffold(
      appBar: AppBar(title: const Text('الودجت على الشاشة')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        itemCount: _widgets.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final (provider, name, about) = _widgets[i];
          return Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: AppColors.cardDark,
              boxShadow: AppColors.cardShadow,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: style(
                              15, AppColors.textPrimary, FontWeight.w600)),
                      Text(about, style: style(12, AppColors.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: () => _add(context, provider),
                  child: const Text('أضف'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
