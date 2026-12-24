import 'package:flutter/material.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/streak_store.dart';

/// «سلسلة الأيام»: how many days in a row the wird and the tasbeeh were kept,
/// and the days that were missed shown as something to fill rather than as a
/// chain that broke.
class StreakScreen extends StatelessWidget {
  const StreakScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سلسلة الأيام')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: const [
          _KindCard(
            kind: StreakKind.wird,
            title: 'الورد',
            hint: 'دوس على أي يوم فايت تقضيه، والسلسلة تفضل متصلة.',
          ),
          SizedBox(height: 16),
          _KindCard(
            kind: StreakKind.tasbeeh,
            title: 'التسبيح',
            hint: 'اليوم اللي توصّل فيه للعدد المطلوب بينحسب لوحده.',
          ),
        ],
      ),
    );
  }
}

class _KindCard extends StatefulWidget {
  const _KindCard({
    required this.kind,
    required this.title,
    required this.hint,
  });

  final StreakKind kind;
  final String title;
  final String hint;

  @override
  State<_KindCard> createState() => _KindCardState();
}

class _KindCardState extends State<_KindCard> {
  List<(DateTime, DayState)> _days = const [];
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final days = await StreakStore.lastDays(widget.kind);
    final streak = await StreakStore.currentStreak(widget.kind);
    if (!mounted) return;
    setState(() {
      _days = days;
      _streak = streak;
    });
  }

  Future<void> _fill(int index) async {
    final (day, state) = _days[index];
    await StreakStore.mark(widget.kind, day,
        state == DayState.missed ? DayState.madeUp : DayState.missed);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final missed = StreakStore.missedCount(_days);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(widget.title,
                  style: AppTypography.ui(AppTypography.titleSize,
                      weight: FontWeight.w600, color: AppColors.textPrimary)),
              const Spacer(),
              Text('${arabicDigits(_streak)} يوم متتالي',
                  style: AppTypography.ui(AppTypography.labelSize,
                      weight: FontWeight.w600, color: AppColors.mutedGold)),
            ],
          ),
          const SizedBox(height: 4),
          Text(widget.hint,
              style: AppTypography.ui(AppTypography.captionSize,
                  color: AppColors.textMuted, height: 1.6)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _days.length; i++) _dayDot(i),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            missed == 0
                ? 'مفيش يوم فايت في آخر ${arabicDigits(_days.length)} يوم.'
                : 'فايتك ${arabicDigits(missed)} يوم — دوس عليهم تقضيهم.',
            style: AppTypography.ui(AppTypography.captionSize,
                color: missed == 0 ? AppColors.textMuted : AppColors.warning),
          ),
        ],
      ),
    );
  }

  Widget _dayDot(int index) {
    final (day, state) = _days[index];
    final now = DateTime.now();
    final isToday = day.day == now.day && day.month == now.month;
    final filled = state != DayState.missed;
    final madeUp = state == DayState.madeUp;
    return GestureDetector(
      onTap: () => _fill(index),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled
              ? (madeUp ? AppColors.goldGlow : AppColors.deepEmerald)
              : Colors.transparent,
          border: Border.all(
            color: filled
                ? (madeUp ? AppColors.mutedGold : AppColors.deepEmerald)
                : (isToday ? AppColors.mutedGold : AppColors.glassBorder),
            width: isToday ? 1.8 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          arabicDigits(day.day),
          style: AppTypography.ui(11,
              weight: FontWeight.w600,
              color: filled
                  ? (madeUp ? AppColors.mutedGold : AppColors.cream)
                  : AppColors.textMuted),
        ),
      ),
    );
  }
}
