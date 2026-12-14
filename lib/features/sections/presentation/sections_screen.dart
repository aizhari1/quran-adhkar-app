import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_colors.dart';
import 'illustrated_tile.dart';
import '../../settings/presentation/settings_screen.dart';

class SectionsScreen extends ConsumerWidget {
  const SectionsScreen({super.key});

  static const _items = [
    (
      'استمع للقرآن',
      'تلاوة الآيات بصوت القارئ اللي تختاره',
      AppIcon.play,
      '/ayah',
      [Color(0xFF355F52), Color(0xFF192727)]
    ),
    (
      'القبلة',
      'اتّجاه الكعبة من موقعك',
      AppIcon.compass,
      '/qibla',
      [Color(0xFF5E563C), Color(0xFF192727)]
    ),
    (
      'صمّم صورة لآية',
      'اختار آية وشاركها بصورة',
      AppIcon.picture,
      '/ayahimage',
      [Color(0xFF73533D), Color(0xFF242C2A)]
    ),
    (
      'التسبيح',
      'عدّ تسبيحك واحفظ تقدّمك',
      AppIcon.tasbeeh,
      '/tasbeeh',
      [Color(0xFF255754), Color(0xFF122528)]
    ),
    (
      'مواقيت الصلاة',
      'الوقت والصلاة القادمة',
      AppIcon.prayer,
      '/prayer',
      [Color(0xFF3F4E65), Color(0xFF15272A)]
    ),
    (
      'الختمة',
      'خطّط لختمتك وتابع تقدّمك',
      AppIcon.mushafOpen,
      '/quran/khatma',
      [Color(0xFF4A643E), Color(0xFF172822)]
    ),
    (
      'الأذكار',
      'الصباح والمساء وباقي الأبواب',
      AppIcon.adhkar,
      '/adhkar',
      [Color(0xFF554762), Color(0xFF24232E)]
    ),
    (
      'سلسلة الأيام',
      'تابع أيام الورد والتسبيح',
      AppIcon.calendar,
      '/streak',
      [Color(0xFF615B48), Color(0xFF222724)]
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: const Text('الأقسام'), actions: [
            _RoundAction(
                tooltip: 'تغيير المظهر',
                icon: AppColors.isDark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                onPressed: () => ref
                    .read(appSettingsProvider.notifier)
                    .setThemeMode(
                        AppColors.isDark ? ThemeMode.light : ThemeMode.dark)),
            const SizedBox(width: 3),
            _RoundAction(
                tooltip: 'الإعدادات',
                icon: Icons.settings_outlined,
                onPressed: () => context.push('/settings')),
            const SizedBox(width: 10),
          ]),
          body: CustomScrollView(slivers: [
            SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                sliver: SliverToBoxAdapter(
                  child: IllustratedTile(
                      hero: true,
                      title: 'إذاعة القرآن الكريم',
                      subtitle: 'البث المباشر من القاهرة · اسمع جوه التطبيق',
                      icon: AppIcon.mic,
                      colors: const [
                        Color(0xFF476758),
                        Color(0xFF1A3932),
                        Color(0xFF102521)
                      ],
                      // Plays the station's own live stream inside the app; the
                      // official site is still one tap away from that screen.
                      onTap: () => context.push('/radio')),
                )),
            SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 9),
                sliver: SliverToBoxAdapter(
                  child: Text('أدواتك اليومية',
                      style: TextStyle(
                          color: AppColors.mutedGold,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                )),
            SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 240,
                      mainAxisExtent: 105,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12),
                  itemCount: _items.length,
                  itemBuilder: (context, i) {
                    final (title, subtitle, icon, route, colors) = _items[i];
                    return IllustratedTile(
                        title: title,
                        subtitle: subtitle,
                        icon: icon,
                        colors: colors,
                        onTap: () => context.push(route));
                  },
                )),
          ]),
        ),
      );
}

class _RoundAction extends StatelessWidget {
  const _RoundAction(
      {required this.tooltip, required this.icon, required this.onPressed});
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton.outlined(
        tooltip: tooltip,
        icon: Icon(icon, size: 20),
        onPressed: onPressed,
        style: IconButton.styleFrom(
            side: BorderSide(color: AppColors.glassBorder)),
      );
}
