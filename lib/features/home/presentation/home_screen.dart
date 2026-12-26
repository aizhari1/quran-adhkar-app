import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../quran/data/quran_text.dart';
import '../../quran/data/surah_metadata.dart';
import '../../settings/presentation/grant_banner.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/expressive.dart';
import '../../hijri/data/hijri_month.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_icons.dart';
import '../../prayer_times/data/prayed_store.dart';
import '../../prayer_times/presentation/prayer_mark_sheet.dart';
import '../../prayer_times/presentation/prayer_times_screen.dart';
import '../../quran/data/last_page.dart';
import '../../quran/data/surah_metadata.dart';
import '../../quran/khatma/presentation/khatma_screen.dart';
import '../../quran/data/quran_pages.dart';
import '../../wird/presentation/wird_card.dart';

/// Home, set in the cream and olive system: paper ground, olive as the working
/// colour, gold only for rules and accents, and an eight-point star used as the
/// one repeated motif.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hour = DateTime.now().hour;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 136),
          children: [
            _Header(hour: hour),
            const SizedBox(height: 12),
            const GrantBanner(),
            const SizedBox(height: 4),
            // The next prayer is the only thing on this page that is true for
            // a few minutes and then is not, so it comes first.
            const _Reveal(index: 0, child: _NextPrayerCard()),
            const SizedBox(height: 16),
            const _Reveal(index: 0, child: _ContinueReadingCard()),
            const SizedBox(height: 14),
            const _Reveal(index: 0, child: TodayAyahCard()),
            const SizedBox(height: 14),
            const _Reveal(index: 1, child: _HomeKhatmaCards()),
            const SizedBox(height: 16),
            const _Reveal(index: 1, child: WirdCard()),
            const SizedBox(height: 18),
            const _Reveal(index: 2, child: _QuickActions()),
            const SizedBox(height: 18),
            const _Reveal(index: 3, child: _BasmalaCard()),
            const SizedBox(height: 18),
            _Reveal(index: 4, child: _AdhkarCard(hour: hour)),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------- header

class _Header extends StatefulWidget {
  const _Header({required this.hour});
  final int hour;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  late int hour = widget.hour;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    // The greeting has to change while the app stays open: noon, 5pm and 10pm
    // arrive without anything else rebuilding this widget.
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      final now = DateTime.now().hour;
      if (now != hour && mounted) setState(() => hour = now);
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  String get _greeting {
    if (hour >= 5 && hour < 12) return 'صباح الخير';
    if (hour >= 12 && hour < 17) return 'نهارك سعيد';
    if (hour >= 17 && hour < 22) return 'مساء الخير';
    return 'تصبح على خير';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formatDateArabic(DateTime.now()),
                style: TextStyle(
                    fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 2),
              Text(
                hijriDateArabic(DateTime.now()),
                style: TextStyle(fontSize: 11.5, color: AppColors.mutedGold),
              ),
            ],
          ),
        ),
        _RoundIcon(
          icon: AppIcon.gear,
          onTap: () => context.push('/settings'),
        ),
      ],
    );
  }
}

/// ١٤ رجب ١٤٤٨ ه — the same Umm al-Qura calendar the app's own Hijri screen
/// reads, so the two never disagree on a date.
String hijriDateArabic(DateTime date) {
  final hijri = hijriOf(date);
  return '${arabicDigits(hijri.day)} ${hijri.monthName} ${arabicDigits(hijri.year)} ه';
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});
  final AppIcon icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.glassFill,
      // The gear is the only control on this header; without a surface under it
      // it looked orphaned once the card borders went.
      elevation: 2,
      shadowColor: const Color(0x33000000),
      shape: CircleBorder(
          side: BorderSide(color: AppColors.borderLight)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: AppIconView(icon,
              size: 20, color: AppColors.deepEmerald, strokeWidth: 1.6),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- basmala card

class _BasmalaCard extends StatelessWidget {
  const _BasmalaCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 168,
      decoration: BoxDecoration(
        color: AppColors.isDark ? AppColors.deepEmeraldDark : AppColors.deepEmerald,
        borderRadius: BorderRadius.circular(28),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: -30,
            top: -30,
            child: StarMotif(
                size: 150, color: AppColors.warmIvory.withOpacity(0.07)),
          ),
          Positioned(
            right: -18,
            bottom: -34,
            child: StarMotif(
                size: 110, color: AppColors.mutedGoldLight.withOpacity(0.16)),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'ScheherazadeNew',
                    fontSize: 26,
                    height: 1.7,
                    color: AppColors.warmIvory,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 44,
                  height: 1,
                  color: AppColors.mutedGoldLight.withOpacity(0.8),
                ),
                const SizedBox(height: 8),
                Text(
                  'واصل وردك اليومي',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.warmIvory.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ prayer card

class _NextPrayerCard extends ConsumerStatefulWidget {
  const _NextPrayerCard();

  @override
  ConsumerState<_NextPrayerCard> createState() => _NextPrayerCardState();
}

class _NextPrayerCardState extends ConsumerState<_NextPrayerCard> {
  Timer? _ticker;
  DateTime _now = DateTime.now();
  final _prayedStore = const PrayedStore();
  Set<String> _prayed = {};

  @override
  void initState() {
    super.initState();
    _loadPrayed();
    // The card carries a live countdown, so it ticks once a second rather than
    // freezing at whatever second the screen was built on.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _loadPrayed() async {
    final prayed = await _prayedStore.read(_now);
    if (mounted) setState(() => _prayed = prayed);
  }

  /// Records that a prayer was prayed. A prayer whose time has not come cannot
  /// be marked: a tick that says «صليت» about a prayer that is still ahead
  /// would be a claim that is not true. A prayer that is already marked opens
  /// the edit sheet rather than being taken away, so a correction does not mean
  /// removing the record and putting it back.
  Future<void> _markPrayed(String id, String name, DateTime time) async {
    if (time.isAfter(_now)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لسه ماجاش وقتها')),
      );
      return;
    }
    if (_prayed.contains(id)) {
      final wants = await showPrayerMarkSheet(
        context,
        name: name,
        time: time,
        prayed: true,
      );
      if (wants == null || !mounted) return;
      final prayed = await _prayedStore.set(_now, id, wants);
      if (mounted) setState(() => _prayed = prayed);
      return;
    }
    final prayed = await _prayedStore.set(_now, id, true);
    if (mounted) setState(() => _prayed = prayed);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(prayerTimesProvider);
    final times = state.times;
    if (times == null) return const SizedBox.shrink();

    final schedule = <String, DateTime>{
      'الفجر': times.fajr,
      'الشروق': times.sunrise,
      'الظهر': times.dhuhr,
      'العصر': times.asr,
      'المغرب': times.maghrib,
      'العشاء': times.isha,
    };
    final entries = schedule.entries.toList();
    var index = entries.indexWhere((e) => e.value.isAfter(_now));
    var next = index == -1 ? entries.first : entries[index];
    var previous = index <= 0 ? null : entries[index - 1];
    // After isha the card is about tomorrow's fajr, and it says so: the row of
    // five under it still carries today's times, and the two can differ by a
    // minute across midnight without either being wrong.
    var isTomorrow = false;
    if (index == -1) {
      isTomorrow = true;
      final params = state.method.getParameters()..madhab = state.madhab;
      final tomorrow = PrayerTimes(
        state.coordinates,
        DateComponents.from(_now.add(const Duration(days: 1))),
        params,
      );
      next = MapEntry('الفجر', tomorrow.fajr);
      previous = MapEntry('العشاء', times.isha);
    }

    final remaining = next.value.difference(_now);
    final window = previous == null
        ? const Duration(hours: 6)
        : next.value.difference(previous.value);
    final done = window.inSeconds == 0
        ? 0.0
        : (1 - remaining.inSeconds / window.inSeconds).clamp(0.0, 1.0);

    // The fill is a fixed dark green in every theme and at every hour, so the
    // ink on it is fixed too. These are literals on purpose: any token that
    // moves with the theme or the season is what made this card dark-on-dark.
    const ink = Color(0xFFF8FAF0);
    const muted = Color(0xBFF8FAF0);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () => context.go('/prayer'),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.isDark ? Ex.greenDeep : Ex.greenDeep,
            borderRadius: BorderRadius.circular(26),
            boxShadow: AppColors.cardShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // The drawn arch, at the foot of the card, where the references
              // put their photograph. Words sit above it.
              Positioned.fill(
                child: CustomPaint(
                  painter: ArchOrnament(opacity: 0.5, feetOnly: true)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppIconView(AppIcon.prayer,
                            size: 16, color: muted, strokeWidth: 1.5),
                        const SizedBox(width: 6),
                        Text('الصلاة القادمة',
                            style: TextStyle(fontSize: 12, color: muted)),
                        const Spacer(),
                        Text(state.cityName,
                            style: TextStyle(fontSize: 12, color: muted)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (isTomorrow)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('غدًا',
                                style: TextStyle(
                                    fontSize: 12, color: muted)),
                          ),
                        if (isTomorrow) const SizedBox(width: 6),
                        Text(
                          next.key,
                          style: TextStyle(
                            fontFamily: AppTypography.classicArabic,
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                            color: ink,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            formatTimeArabic(next.value),
                            style: TextStyle(
                              fontFamily: AppTypography.classicArabic,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: ink.withOpacity(0.9),
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          formatCountdownArabic(remaining),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: done),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 4,
                          backgroundColor: ink.withOpacity(0.12),
                          valueColor: const AlwaysStoppedAnimation(
                            Color(0xFFE7C77E),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // The five prayers, not the six entries: sunrise is on
                        // the schedule but it is not a prayer and cannot be
                        // marked as one.
                        for (final (id, name, time) in [
                          ('fajr', 'الفجر', times.fajr),
                          ('dhuhr', 'الظهر', times.dhuhr),
                          ('asr', 'العصر', times.asr),
                          ('maghrib', 'المغرب', times.maghrib),
                          ('isha', 'العشاء', times.isha),
                        ])
                          _PrayerTick(
                            name: name,
                            time: time,
                            ink: ink,
                            muted: muted,
                            isNext: name == next.key,
                            now: _now,
                            prayed: _prayed.contains(id),
                            onTap: () => _markPrayed(id, name, time),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrayerTick extends StatelessWidget {
  const _PrayerTick({
    required this.name,
    required this.time,
    required this.ink,
    required this.muted,
    required this.isNext,
    required this.now,
    required this.prayed,
    required this.onTap,
  });

  final String name;
  final DateTime time;
  final Color ink;
  final Color muted;
  final bool isNext;
  final DateTime now;

  /// The user has marked this prayer as prayed today.
  final bool prayed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final past = time.isBefore(now);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        // A daily tap: the target is the whole cell, never the dot.
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          children: [
            Text(
              name,
              style: TextStyle(
                fontSize: 11,
                color: isNext ? ink : muted,
                fontWeight: isNext ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              formatTimeArabic(time),
              style: TextStyle(
                fontSize: 11,
                color: past ? muted.withOpacity(0.7) : ink.withOpacity(0.85),
                fontWeight: isNext ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 3),
            // The mark is the user's, not the calculation's: a ring when the time has
            // come and nothing is recorded, a filled tick when it has.
            SizedBox(
              height: 18,
              child: prayed
                  ? Icon(Icons.check_circle,
                      size: 17,
                      color: isNext ? ink : AppColors.mutedGold)
                  : (past
                      ? Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: muted.withOpacity(0.75), width: 1.2),
                          ),
                        )
                      : const SizedBox.shrink()),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ quick actions

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            icon: AppIcon.quran,
            label: 'المصحف',
            onTap: () => context.push('/mushaf'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionTile(
            icon: AppIcon.adhkar,
            label: 'الأذكار',
            onTap: () => context.go('/adhkar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionTile(
            icon: AppIcon.tasbeeh,
            label: 'التسبيح',
            onTap: () => context.push('/tasbeeh'),
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final AppIcon icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.glassFill,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Column(
            children: [
              AppIconView(icon, size: 24, color: AppColors.deepEmerald),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------- continue reading

class _ContinueReadingCard extends ConsumerWidget {
  const _ContinueReadingCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(lastPageProvider).clamp(1, 604);
    final pages = ref.watch(mushafProvider).valueOrNull;
    final label = pages == null || pages.length < page
        ? null
        : surahByNumber((((pages[page - 1] as List).first) as List)[0] as int)
            .nameArabic;
    return Material(
      color: const Color(0xFFF4EDE0),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => context.push('/mushaf?page=$page'),
        child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(children: [
              Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                      color: const Color(0xFF163B32),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Center(
                      child: AppIconView(AppIcon.mushafOpen,
                          color: Color(0xFFE8CB92), size: 24))),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('أكمل القراءة',
                        style:
                            TextStyle(fontSize: 12, color: Color(0xFF5A6256))),
                    Text(
                        [
                          if (label != null) 'سورة $label',
                          'صفحة ${arabicDigits(page)}'
                        ].join(' · '),
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF193D31))),
                  ])),
              const AppIconView(AppIcon.chevron,
                  size: 16, color: Color(0xFF193D31), strokeWidth: 1.6),
            ])),
      ),
    );
  }
}

class _HomeKhatmaCards extends ConsumerWidget {
  const _HomeKhatmaCards();

  Future<void> _stop(
      BuildContext context, KhatmaPlan plan, KhatmaNotifier notifier) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('إنهاء الختمة الحالية؟'),
              content: const Text(
                  'ستُحذف الخطة وتقدّمها من الجهاز. لن تُسجّل كختمة مكتملة.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('رجوع')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('إنهاء وحذف'))
              ],
            ));
    if (context.mounted && confirmed == true) notifier.deletePlan(plan.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan =
        ref.watch(khatmaProvider).plans.where((p) => p.isActive).firstOrNull;
    final notifier = ref.read(khatmaProvider.notifier);
    return Column(children: [
      if (plan != null) ...[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
              border: Border.all(color: AppColors.glassBorder),
              borderRadius: BorderRadius.circular(22)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(plan.name,
                      style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary))),
              Text(
                  '${arabicDigits(plan.completedPages)} من ${arabicDigits(plan.totalPages)} صفحة',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 12))
            ]),
            const SizedBox(height: 10),
            LinearProgressIndicator(
                borderRadius: BorderRadius.circular(5),
                value: plan.progress,
                minHeight: 5,
                color: AppColors.mutedGold),
            const SizedBox(height: 11),
            Text(
                plan.wirdDoneToday
                    ? 'ورد النهاردة مكتمل'
                    : 'ورد اليوم: صفحة ${arabicDigits(plan.nextStart)} إلى ${arabicDigits(plan.nextEnd)}',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text('الموعد المستهدف: ${formatDateArabic(plan.targetDate)}',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            if (plan.missedDays != null)
              Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                      'أيام بدون ورد مسجّل: ${arabicDigits(plan.missedDays)}',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12))),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 4, children: [
              if (!plan.wirdDoneToday)
                FilledButton(
                    style: FilledButton.styleFrom(
                        foregroundColor: const Color(0xFF17251E),
                        backgroundColor: const Color(0xFFE4BF71)),
                    onPressed: () => context.push(Uri(
                            path: '/mushaf',
                            queryParameters: {
                              'page': '${plan.nextStart}',
                              'khatma': plan.id
                            }).toString()),
                    child: const Text('اقرأ الورد')),
              TextButton(
                  onPressed: () => KhatmaScreen.showPlanEditor(
                      context, notifier,
                      plan: plan),
                  child: const Text('تعديل')),
              TextButton(
                  onPressed: () => _stop(context, plan, notifier),
                  child: const Text('إنهاء الختمة')),
            ]),
          ]),
        ),
        const SizedBox(height: 10),
      ],
      Material(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(20),
          child: ListTile(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: AppColors.glassBorder)),
            title: Text('ختمة جديدة',
                style: TextStyle(
                    color: AppColors.mutedGold, fontWeight: FontWeight.w700)),
            subtitle: const Text('اختار المدة وابدأ وردك'),
            onTap: () => KhatmaScreen.showPlanEditor(context, notifier),
            // A chevron here read as a back arrow. The word says what the tap
            // does: the list of all the user's khatmas.
            trailing: TextButton(
                onPressed: () => context.push('/quran/khatma'),
                child: Text('كل الختمات',
                    style: AppTypography.ui(11.5,
                        color: AppColors.textSecondary))),
          )),
    ]);
  }
}

// ------------------------------------------------------------------- adhkar

/// Where the time-of-day adhkar card goes: the set itself, not the index of
/// every category. The card already says which set it is, so landing on the
/// index made the reader tap the same thing twice.
String adhkarRouteFor(int hour) =>
    hour < 15 ? '/adhkar?set=morning' : '/adhkar?set=evening';

class _AdhkarCard extends StatelessWidget {
  const _AdhkarCard({required this.hour});
  final int hour;

  @override
  Widget build(BuildContext context) {
    final morning = hour < 15;
    return Material(
      color: AppColors.glassFill,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.go(adhkarRouteFor(hour)),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.goldPale,
                  shape: BoxShape.circle,
                ),
                child: AppIconView(
                  morning ? AppIcon.sun : AppIcon.moon,
                  size: 20,
                  color: AppColors.mutedGold,
                  strokeWidth: 1.6,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      morning ? 'أذكار الصباح' : 'أذكار المساء',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'حان وقت الورد',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              AppIconView(AppIcon.back,
                  size: 18, color: AppColors.textMuted, strokeWidth: 1.6),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ pieces

/// A pair of rings. The corner motif used to be an eight-point star; the
/// star is gone from the app, the quiet corner ornament is not.
class StarMotif extends StatelessWidget {
  const StarMotif({super.key, required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _StarPainter(color),
      );
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.012
      ..color = color;
    canvas.drawCircle(centre, size.width / 2, paint);
    canvas.drawCircle(centre, size.width / 3.1, paint);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}

/// Cards settle in one after another instead of appearing all at once.
class _Reveal extends StatefulWidget {
  const _Reveal({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.06),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(Duration(milliseconds: 60 * widget.index), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _fade,
        child: SlideTransition(position: _slide, child: widget.child),
      );
}

// ----------------------------------------------------------------- today's ayah

/// One ayah, on Home, read from the same bundled text the reader uses.
///
/// It used to be that nothing on Home showed an ayah and the only way in was
/// the mushaf page, which is what the user kept landing on. The ayah is picked by the
/// day so it is stable between rebuilds, and tapping it opens that same ayah,
/// not a page.
class TodayAyahCard extends StatefulWidget {
  const TodayAyahCard({super.key, this.today});

  /// The day the ayah is picked from. Only tests pass it: the card itself uses
  /// today, and a still that did not fix the date would change every midnight.
  final DateTime? today;

  static List<(int, int, String, int)>? _cache;

  /// Each ayah with the printed page it sits on, so tapping the card can open
  /// the mushaf at that page instead of a text screen.
  static Future<List<(int, int, String, int)>> _load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/quran/quran.json');
    final data = jsonDecode(raw) as List<dynamic>;
    final flat = <(int, int, String, int)>[];
    for (var p = 0; p < data.length; p++) {
      for (final a in data[p] as List<dynamic>) {
        final ayah = a as List<dynamic>;
        flat.add((
          ayah[0] as int,
          ayah[1] as int,
          joinBrokenWords(ayah[2] as String),
          p + 1,
        ));
      }
    }
    // The parsed list is cached, not the future: a future cached in one zone
    // never completes its listeners in another, which is why this card stayed
    // empty in the second theme a test rendered.
    _cache = flat;
    return flat;
  }

  /// The ayah this card shows on a given day, with the printed page it is on.
  /// Public so a test can pin the day and check where a tap would land.
  static Future<(int, int, String, int)> forDay(DateTime day) async {
    final flat = await _load();
    return flat[dayNumber(day) % flat.length];
  }

  /// Days since 2000-01-01, counted on the calendar date in UTC.
  ///
  /// Counted in local time, the difference carried the clock change with it:
  /// in Egypt the summer days came out one short, so one day repeated the
  /// previous day's ayah and another skipped one.
  static int dayNumber(DateTime day) => DateTime.utc(day.year, day.month, day.day)
      .difference(DateTime.utc(2000))
      .inDays;

  @override
  State<TodayAyahCard> createState() => _TodayAyahCardState();
}

class _TodayAyahCardState extends State<TodayAyahCard>
    with WidgetsBindingObserver {
  (int, int, String, int)? _ayah;
  int? _day;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    if (widget.today == null) WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    if (widget.today == null) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  /// The day is read again on every resume and at midnight, not once in
  /// initState: the app keeps a foreground service alive for days, so a card
  /// that only looked at the clock when it was first built showed the same
  /// ayah until the app was killed.
  void _refresh() {
    final now = DateTime.now();
    final day = TodayAyahCard.dayNumber(widget.today ?? now);
    if (day == _day) return;
    _day = day;
    _midnight?.cancel();
    if (widget.today == null) {
      final next = DateTime(now.year, now.month, now.day + 1);
      _midnight = Timer(
          next.difference(now) + const Duration(seconds: 1), _refresh);
    }
    TodayAyahCard.forDay(widget.today ?? now).then((ayah) {
      if (!mounted) return;
      setState(() => _ayah = ayah);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final ayah = _ayah;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.glassBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Straight to the printed page the ayah is on: the card is an entry
        // to the user's mushaf, not to a text screen about the ayah.
        onTap: ayah == null
            ? null
            : () => context.push('/mushaf?page=${ayah.$4}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIconView(AppIcon.mushafOpen,
                      size: 16, color: AppColors.mutedGold, strokeWidth: 1.5),
                  const SizedBox(width: 6),
                  Text('آية اليوم',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedGold)),
                  const Spacer(),
                  if (ayah != null)
                    Text(
                      'سورة ${surahByNumber(ayah.$1).nameArabic} • آية ${arabicDigits(ayah.$2)}',
                      style: TextStyle(
                          fontSize: 11, color: AppColors.textMuted),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                ayah?.$3 ?? '…',
                style: TextStyle(
                  fontFamily: 'ScheherazadeNew',
                  fontSize: 22,
                  height: 1.9,
                  color: AppColors.textPrimary,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
