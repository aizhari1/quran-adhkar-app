import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../settings/presentation/settings_screen.dart';

/// One entry in the sections list.
class _Section {
  const _Section(this.title, this.subtitle, this.icon, this.route);
  final String title;
  final String subtitle;
  final AppIcon icon;
  final String route;
}

class _Group {
  const _Group(this.heading, this.sections);
  final String heading;
  final List<_Section> sections;
}

class SectionsScreen extends ConsumerWidget {
  const SectionsScreen({super.key});

  /// Every section the app has, grouped by what it is for. The order inside a
  /// group is the order it is used in, not the order it was built in.
  static const _groups = <_Group>[
    _Group('القرآن', [
      _Section('المصحف', 'المصحف كامل، بصفحاته المطبوعة', AppIcon.mushafOpen,
          '/quran'),
      _Section('استمع للقرآن', 'تلاوة الآيات بصوت القارئ اللي تختاره',
          AppIcon.play, '/ayah'),
      _Section('إذاعة القرآن الكريم', 'البث المباشر من القاهرة جوه التطبيق',
          AppIcon.mic, '/radio'),
      _Section('الختمة', 'خطّط لختمتك وتابع تقدّمك', AppIcon.bookmark,
          '/quran/khatma'),
    ]),
    _Group('الصلاة', [
      _Section('مواقيت الصلاة', 'الوقت والصلاة القادمة', AppIcon.prayer,
          '/prayer'),
      _Section('القبلة', 'اتّجاه الكعبة من موقعك', AppIcon.compass, '/qibla'),
      _Section('صلوات المدن', 'شهر كامل لكل مدينة تحفظها', AppIcon.calendar,
          '/cities-prayers'),
      _Section('إمساكية رمضان', 'إمساك وإفطار لكل يوم في رمضان، بالهجري والميلادي',
          AppIcon.moon, '/imsakiyya'),
    ]),
    _Group('الذكر', [
      _Section('الأذكار', 'الصباح والمساء وباقي الأبواب', AppIcon.adhkar,
          '/adhkar'),
      _Section('الاستغفار والذكر', 'عدّاد بالدايرة، والذكر من الحديث',
          AppIcon.heart, '/dhikr'),
      _Section('التسبيح', 'عدّ تسبيحك واحفظ تقدّمك', AppIcon.tasbeeh,
          '/tasbeeh'),
    ]),
    _Group('تعلّم', [
      _Section('أسماء الله الحسنى', 'التسعة والتسعون كما وردت في رواية الترمذي',
          AppIcon.textSize, '/asma'),
      _Section('قصص الأنبياء', 'السور التي سمّاها الله بأسماء أنبيائه، مع التفسير',
          AppIcon.indexList, '/qasas'),
      _Section('السيرة النبوية', 'بدء الوحي والمناقب والمغازي، بترتيب البخاري',
          AppIcon.kaaba, '/seerah'),
      _Section('سلسلة الأيام', 'تابع أيام الورد والتسبيح', AppIcon.calendar,
          '/streak'),
      _Section('التقويم الهجري', 'الشهر كامل، والمناسبات وأيام الصيام',
          AppIcon.moon, '/hijri'),
      _Section('صمّم صورة لآية', 'اختار آية وشاركها بصورة', AppIcon.picture,
          '/ayahimage'),
      _Section('الأحاديث', 'الأربعون النووية، نصها كما ورد', AppIcon.mushafOpen,
          '/hadith'),
      _Section('ركن الأطفال', 'الصلاة والوضوء والتشهد، بكلمات الحديث نفسه',
          AppIcon.heart, '/kids'),
      _Section('الكتب الستة', 'البخاري ومسلم والسنن الأربعة، كاملة وبلا إنترنت',
          AppIcon.quran, '/kutub'),
      _Section('المكتبة الصوتية', 'قراء الإذاعة المصرية، مرتل ومجوّد، تتحمّل وتشتغل '
          'من غير نت', AppIcon.headphones, '/audio'),
    ]),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            automaticallyImplyLeading: false,
            toolbarHeight: 62,
            titleSpacing: 18,
            centerTitle: false,
            title: Text('الأقسام',
                style: TextStyle(
                    fontFamily: AppTypography.classicArabic,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    // Amiri's ascenders run past its em box, so the line needs
                    // headroom or the bar clips the top of the word.
                    height: 1.6,
                    color: AppColors.textPrimary)),
            actions: [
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
            ],
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            child: CustomScrollView(
              slivers: [
                for (var g = 0; g < _groups.length; g++) ...[
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(18, g == 0 ? 10 : 14, 18, 10),
                    sliver: SliverToBoxAdapter(
                        child: _GroupHeading(_groups[g].heading)),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: _GroupGrid(
                        sections: _groups[g].sections,
                        accentFirst: g == 0,
                      ),
                    ),
                  ),
                ],
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                      0, 0, 0, 24 + MediaQuery.of(context).padding.bottom),
                  sliver: const SliverToBoxAdapter(child: SizedBox.shrink()),
                ),
              ],
            ),
          ),
        ),
      );
}

/// Two cards to a row at the same height. A group with an odd number of
/// sections ends on one card that spans the full width, so no group is left
/// with a hole in the second column.
class _GroupGrid extends StatelessWidget {
  const _GroupGrid({required this.sections, required this.accentFirst});

  final List<_Section> sections;

  /// Only the first group's first card is the accent card.
  final bool accentFirst;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < sections.length; i += 2) {
      final first = sections[i];
      final second = i + 1 < sections.length ? sections[i + 1] : null;
      rows.add(Padding(
        padding: EdgeInsets.only(bottom: i + 2 < sections.length ? 10 : 0),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 126,
                child: _SectionCard(
                  title: first.title,
                  subtitle: first.subtitle,
                  icon: first.icon,
                  accent: accentFirst && i == 0,
                  onTap: () => context.push(first.route),
                ),
              ),
            ),
            if (second != null) ...[
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 126,
                  child: _SectionCard(
                    title: second.title,
                    subtitle: second.subtitle,
                    icon: second.icon,
                    accent: false,
                    onTap: () => context.push(second.route),
                  ),
                ),
              ),
            ],
          ],
        ),
      ));
    }
    return Column(children: rows);
  }
}

/// A group's name with a hairline running to the edge of the page, so the
/// groups read as one list with headings rather than four separate screens.
class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(text,
              style: TextStyle(
                  fontFamily: AppTypography.classicArabic,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  color: AppColors.mutedGold)),
          const SizedBox(width: 10),
          Expanded(
            child: Container(height: 1, color: AppColors.glassBorder),
          ),
        ],
      );
}

/// The one card style the whole screen uses: a cream surface with a gold
/// hairline, the icon in a green plate, the name, then what it does. Every card
/// is the same height, so a group of three and a group of six line up.
class _SectionCard extends StatelessWidget {
  const _SectionCard(
      {required this.title,
      required this.subtitle,
      required this.icon,
      required this.accent,
      required this.onTap});

  final String title;
  final String subtitle;
  final AppIcon icon;

  /// The first card leads the screen: it is the only one filled with the app's
  /// green, so the eye lands there first.
  final bool accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: accent ? const Color(0x66D6B47B) : AppColors.glassBorder),
              gradient: accent
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF47653F), Color(0xFF2F4430)])
                  : null,
              color: accent ? null : AppColors.glassFill,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    color: accent
                        ? const Color(0x1FF4EFB1)
                        : AppColors.deepEmerald.withOpacity(
                            AppColors.isDark ? 0.34 : 0.12),
                    border: Border.all(
                        color: accent
                            ? const Color(0x55F4EFB1)
                            : AppColors.deepEmerald
                                .withOpacity(AppColors.isDark ? 0.55 : 0.26)),
                  ),
                  child: Center(
                      child: AppIconView(icon,
                          size: 20,
                          color: accent
                              ? AppColors.goldPale
                              : AppColors.deepEmerald)),
                ),
                const Spacer(),
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 14.5,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: accent
                            ? const Color(0xFFF6F2DE)
                            : AppColors.textPrimary)),
                const SizedBox(height: 4),
                // Two lines are always reserved, so a one-line description does
                // not lift its title above the title beside it.
                SizedBox(
                  height: 31,
                  child: Text(subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 11.5,
                          height: 1.35,
                          color: accent
                              ? const Color(0xCCF6F2DE)
                              : AppColors.textSecondary)),
                ),
              ],
            ),
          ),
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
