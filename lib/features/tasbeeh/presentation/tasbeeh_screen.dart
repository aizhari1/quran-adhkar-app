import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../progress/data/streak_store.dart';
import '../data/tasbeeh_prefs.dart';

/// The bundled adhkar, with the count each is usually said to.
const List<({String text, int target})> kBundledDhikr = [
  (text: 'سُبْحَانَ ٱللَّهِ', target: 33),
  (text: 'ٱلْحَمْدُ لِلَّهِ', target: 33),
  (text: 'ٱللَّهُ أَكْبَرُ', target: 33),
  (text: 'لَا إِلَٰهَ إِلَّا ٱللَّهُ', target: 100),
  (text: 'أَسْتَغْفِرُ ٱللَّهَ', target: 100),
  (text: 'سُبْحَانَ ٱللَّهِ وَبِحَمْدِهِ', target: 100),
];

/// 0 means no limit: the counter keeps counting and nothing is marked complete.
const List<int> kTargetPresets = [33, 100, 1000, 0];

String _todayKey(DateTime now) =>
    '${now.year.toString().padLeft(4, '0')}-'
    '${now.month.toString().padLeft(2, '0')}-'
    '${now.day.toString().padLeft(2, '0')}';

class TasbeehState {
  final String name;
  final String nameArabic;
  final int count;
  final int target;
  final int total;
  final String dayKey;
  final int dayCount;
  final int streakDays;
  final List<CustomDhikr> custom;

  const TasbeehState({
    required this.name,
    required this.nameArabic,
    this.count = 0,
    this.target = 33,
    this.total = 0,
    this.dayKey = '',
    this.dayCount = 0,
    this.streakDays = 0,
    this.custom = const [],
  });

  bool get unlimited => target == 0;

  TasbeehState copyWith({
    String? name,
    String? nameArabic,
    int? count,
    int? target,
    int? total,
    String? dayKey,
    int? dayCount,
    int? streakDays,
    List<CustomDhikr>? custom,
  }) {
    return TasbeehState(
      name: name ?? this.name,
      nameArabic: nameArabic ?? this.nameArabic,
      count: count ?? this.count,
      target: target ?? this.target,
      total: total ?? this.total,
      dayKey: dayKey ?? this.dayKey,
      dayCount: dayCount ?? this.dayCount,
      streakDays: streakDays ?? this.streakDays,
      custom: custom ?? this.custom,
    );
  }
}

final tasbeehProvider =
    StateNotifierProvider<TasbeehNotifier, TasbeehState>((ref) {
  return TasbeehNotifier(ref.watch(tasbeehPrefsProvider));
});

class TasbeehNotifier extends StateNotifier<TasbeehState> {
  TasbeehNotifier(this._prefs)
      : super(const TasbeehState(
          name: 'سبحان الله',
          nameArabic: 'سُبْحَانَ ٱللَّهِ',
        )) {
    _load();
  }

  final TasbeehPrefs _prefs;

  Future<void> _load() async {
    final s = await _prefs.load();
    final streak = await StreakStore.currentStreak(StreakKind.tasbeeh);
    if (s != null) {
      state = TasbeehState(
        name: s.name,
        nameArabic: s.nameArabic,
        count: s.count,
        target: s.target,
        total: s.total,
        dayKey: s.dayKey,
        dayCount: s.dayCount,
        streakDays: streak,
        custom: s.custom,
      );
    } else {
      state = state.copyWith(streakDays: streak);
    }
  }

  Future<void> _persist() async {
    await _prefs.save(TasbeehSnapshot(
      name: state.name,
      nameArabic: state.nameArabic,
      count: state.count,
      target: state.target,
      total: state.total,
      dayKey: state.dayKey,
      dayCount: state.dayCount,
      custom: state.custom,
    ));
  }

  void increment() {
    HapticFeedback.lightImpact();
    final today = _todayKey(DateTime.now());
    final sameDay = state.dayKey == today;
    final dayCount = (sameDay ? state.dayCount : 0) + 1;
    final count = state.count + 1;
    state = state.copyWith(
      count: count,
      total: state.total + 1,
      dayKey: today,
      dayCount: dayCount,
    );
    _persist();

    // One round of 33 in a day keeps the chain alive, whatever the counter is
    // set to: a target of a thousand should not hide a day that had its dhikr.
    // With no limit, the first tap of the day is enough.
    final reached = state.unlimited
        ? dayCount == 1
        : dayCount >= math.min(33, state.target);
    if (reached) {
      StreakStore.mark(StreakKind.tasbeeh, DateTime.now(), DayState.done)
          .then((_) async {
        final streak = await StreakStore.currentStreak(StreakKind.tasbeeh);
        if (mounted) state = state.copyWith(streakDays: streak);
      });
    }
  }

  /// Clears the counter, never the record: today's count and the running total
  /// survive a reset, because they are a record of what was said, not a
  /// progress bar to start over.
  void reset() {
    state = state.copyWith(count: 0);
    _persist();
  }

  void setTarget(int target) {
    state = state.copyWith(target: target);
    _persist();
  }

  void select({required String name, required String arabic, int? target}) {
    state = TasbeehState(
      name: name,
      nameArabic: arabic,
      target: target ?? state.target,
      total: state.total,
      dayKey: state.dayKey,
      dayCount: state.dayCount,
      streakDays: state.streakDays,
      custom: state.custom,
    );
    _persist();
  }

  void addCustom(String text, {int target = 33}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final custom = [...state.custom, CustomDhikr(text: trimmed, target: target)];
    state = state.copyWith(custom: custom);
    _persist();
    select(name: trimmed, arabic: trimmed, target: target);
  }

  void removeCustom(CustomDhikr item) {
    state = state.copyWith(
        custom: [
      for (final c in state.custom)
        if (c.text != item.text) c,
    ]);
    _persist();
  }
}

class TasbeehScreen extends ConsumerWidget {
  const TasbeehScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tasbeehProvider);
    final notifier = ref.read(tasbeehProvider.notifier);
    final progress = state.unlimited || state.target == 0
        ? null
        : (state.count % state.target) / state.target;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('السَّبحة'),
        actions: [
          IconButton(
            tooltip: 'تصفير العدّاد',
            icon: const AppIconView(AppIcon.reset,
                size: 22, strokeWidth: 1.6),
            onPressed: () => _confirmReset(context, notifier),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final d in kBundledDhikr)
                    _SelectedChip(
                      selected: state.nameArabic == d.text,
                      child: _DhikrChip(
                        label: d.text,
                        selected: state.nameArabic == d.text,
                        onTap: () => notifier.select(
                            name: d.text, arabic: d.text, target: d.target),
                      ),
                    ),
                  for (final c in state.custom)
                    _SelectedChip(
                      selected: state.nameArabic == c.text,
                      child: _DhikrChip(
                        label: c.text,
                        selected: state.nameArabic == c.text,
                        onTap: () => notifier.select(
                            name: c.text, arabic: c.text, target: c.target),
                        onLongPress: () => notifier.removeCustom(c),
                      ),
                    ),
                  _AddChip(
                      onTap: () => _addDhikr(context, notifier, state.target)),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: GestureDetector(
              onTap: notifier.increment,
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cardDark,
                  border: Border.all(color: AppColors.sand, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.deepEmerald.withOpacity(0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 208,
                      height: 208,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 9,
                        backgroundColor:
                            AppColors.deepEmerald.withOpacity(0.18),
                        valueColor:
                            AlwaysStoppedAnimation(AppColors.deepEmerald),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 26),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (state.count == 0)
                            Text(
                              state.nameArabic,
                              style: TextStyle(
                                fontFamily: AppTypography.quranFontFamily,
                                fontSize: 25,
                                height: 1.5,
                                color: AppColors.deepEmerald,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            )
                          else
                            Text(
                              arabicDigits(state.count),
                              style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 62,
                                fontWeight: FontWeight.w800,
                                color: AppColors.deepEmerald,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            state.unlimited
                                ? 'بلا حدّ'
                                : 'من \u2066${arabicDigits(state.target)}\u2069',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 13,
                                color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
                ),
              ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final t in kTargetPresets)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _TargetPill(
                        label: t == 0 ? '∞' : arabicDigits(t),
                        selected: state.target == t,
                        onTap: () => notifier.setTarget(t),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                      child: _Stat(
                          label: 'اليوم', value: arabicDigits(state.dayCount))),
                  const SizedBox(width: 10),
                  Expanded(
                      child:
                          _Stat(label: 'الإجمالي', value: arabicDigits(state.total))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _Stat(
                          label: 'أيام المداومة',
                          value: arabicDigits(state.streakDays))),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'دوس على الدايرة وسبّح',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  color: AppColors.textSecondary.withOpacity(0.75),
                  fontSize: 12),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _addDhikr(
      BuildContext context, TasbeehNotifier notifier, int target) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('أضف ذكرًا'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textDirection: TextDirection.rtl,
          decoration: const InputDecoration(hintText: 'اكتب الذكر'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (text != null && text.trim().isNotEmpty) {
      notifier.addCustom(text, target: target == 0 ? 33 : target);
    }
    controller.dispose();
  }

  Future<void> _confirmReset(
      BuildContext context, TasbeehNotifier notifier) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تصفير العدّاد؟'),
        content: const Text('العدّ الحالي يبدأ من صفر، ويومك والإجمالي يفضلوا كما هم.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('لا')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('نعم')),
        ],
      ),
    );
    if (yes == true) notifier.reset();
  }
}

class _DhikrChip extends StatelessWidget {
  const _DhikrChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.onLongPress,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Material(
          color: selected
              ? AppColors.deepEmerald.withOpacity(0.12)
              : AppColors.cardDark,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            onLongPress: onLongPress,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: selected ? AppColors.deepEmerald : AppColors.sand),
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                      fontFamily: AppTypography.classicArabic,
                      fontSize: 16,
                      color: selected
                          ? AppColors.deepEmerald
                          : AppColors.textPrimary),
                ),
              ),
            ),
          ),
        ),
      );
}

class _AddChip extends StatelessWidget {
  const _AddChip({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.mutedGold),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIconView(AppIcon.plus, size: 16, color: AppColors.mutedGold),
                  const SizedBox(width: 4),
                  Text('أضف ذكرًا',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 13,
                          color: AppColors.mutedGold)),
                ],
              ),
            ),
          ),
        ),
      );
}

class _TargetPill extends StatelessWidget {
  const _TargetPill(
      {required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.deepEmerald : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 58,
            padding: const EdgeInsets.symmetric(vertical: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: selected ? AppColors.deepEmerald : AppColors.sand),
            ),
            child: Text(
              label,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.cream : AppColors.textPrimary),
            ),
          ),
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12,
                    color: AppColors.textSecondary)),
          ],
        ),
      );
}

/// Keeps the chosen dhikr's chip whole on the screen.
///
/// The row scrolls sideways, and the chosen chip used to sit half outside the
/// edge, which reads as a broken chip rather than as a scroll position. When
/// the choice changes, the row scrolls just enough to show that chip, and the
/// scroll is clamped at both ends, so the first chip sits flush with the start
/// and the last with the end.
class _SelectedChip extends StatefulWidget {
  const _SelectedChip({required this.selected, required this.child});

  final bool selected;
  final Widget child;

  @override
  State<_SelectedChip> createState() => _SelectedChipState();
}

class _SelectedChipState extends State<_SelectedChip> {
  void _reveal() {
    if (!mounted) return;
    Scrollable.ensureVisible(
      context,
      alignment: 0.5,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  @override
  void didUpdateWidget(_SelectedChip old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
