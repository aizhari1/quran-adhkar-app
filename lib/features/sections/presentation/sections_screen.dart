import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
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
      'صلوات المدن',
      'شهر كامل لكل مدينة تحفظها',
      AppIcon.calendar,
      '/cities-prayers',
      [Color(0xFF3C5A56), Color(0xFF15292A)]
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
      'التقويم الهجري',
      'الشهر كامل، والمناسبات وأيام الصيام',
      AppIcon.moon,
      '/hijri',
      [Color(0xFF4E5A63), Color(0xFF1D262B)]
    ),
    (
      'سلسلة الأيام',
      'تابع أيام الورد والتسبيح',
      AppIcon.calendar,
      '/streak',
      [Color(0xFF615B48), Color(0xFF222724)]
    ),
  ];

  /// Content sections: reading and learning, as opposed to the daily tools
  /// above. Only sections that actually work are listed here; nothing is shown
  /// as "coming soon".
  static const _learn = [
    (
      'أسماء الله الحسنى',
      'التسعة والتسعون كما وردت في رواية الترمذي',
      AppIcon.star,
      '/asma',
      [Color(0xFF4B4E6B), Color(0xFF212231)]
    ),
    (
      'قصص الأنبياء',
      'السور التي سمّاها الله بأسماء أنبيائه، مع التفسير',
      AppIcon.indexList,
      '/qasas',
      [Color(0xFF4A5A44), Color(0xFF1E2A21)]
    ),
    (
      'السيرة النبوية',
      'بدء الوحي والمناقب والمغازي، بترتيب البخاري',
      AppIcon.kaaba,
      '/seerah',
      [Color(0xFF4E4A38), Color(0xFF232520)]
    ),
    (
      'الأحاديث',
      'الأربعون النووية، نصها كما ورد',
      AppIcon.mushafOpen,
      '/hadith',
      [Color(0xFF5C5238), Color(0xFF232620)]
    ),
    (
      'ركن الأطفال',
      'الصلاة والوضوء والتشهد، بكلمات الحديث نفسه',
      AppIcon.heart,
      '/kids',
      [Color(0xFF4E4459), Color(0xFF232029)]
    ),
    (
      'الكتب الستة',
      'البخاري ومسلم والسنن الأربعة، كاملة وبلا إنترنت',
      AppIcon.quran,
      '/kutub',
      [Color(0xFF44514A), Color(0xFF1C2622)]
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
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: SizedBox(
                    height: 112,
                    child: IllustratedTile(
                      title: 'الاستغفار والذكر',
                      subtitle: 'عدّاد بالدايرة، والذكر من الحديث',
                      icon: AppIcon.heart,
                      colors: const [
                        Color(0xFF5A6B5E),
                        Color(0xFF2C3B33),
                        Color(0xFF16201B)
                      ],
                      onTap: () => context.push('/dhikr')),
                    ),
                  ),
                ),
            SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 9),
                sliver: SliverToBoxAdapter(
                  child: Text('تعلّم واقرأ',
                      style: TextStyle(
                          color: AppColors.mutedGold,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                )),
            SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 520,
                      mainAxisExtent: 92,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10),
                  itemCount: _learn.length,
                  itemBuilder: (context, i) {
                    final (title, subtitle, icon, route, colors) = _learn[i];
                    return _SectionRow(
                        title: title,
                        subtitle: subtitle,
                        icon: icon,
                        colors: colors,
                        onTap: () => context.push(route));
                  },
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

/// A contents row for the learn group: one full-width line per section, with
/// the artwork in a small plate rather than a full tile, so a group of one reads
/// as intentional and a group of six reads as a list.
class _SectionRow extends StatelessWidget {
  const _SectionRow(
      {required this.title,
      required this.subtitle,
      required this.icon,
      required this.colors,
      required this.onTap});

  final String title;
  final String subtitle;
  final AppIcon icon;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: colors),
                    border: Border.all(color: const Color(0x55D6B47B)),
                  ),
                  child: Center(
                      child: AppIconView(icon,
                          size: 22, color: AppColors.goldPale)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 3),
                      Text(subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 12,
                              color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right,
                    size: 20, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      );
}
