import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../quran/khatma/data/khatma_prefs.dart';
import '../data/wird_store.dart';

/// The day's wird, in order. The next unfinished step is the one the user is sent to,
/// and the rest of the chain stays visible so the order is never guessed.
class WirdCard extends ConsumerWidget {
  const WirdCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(wirdProvider);
    final notifier = ref.read(wirdProvider.notifier);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: state.configured
          ? _PlanBody(state: state, notifier: notifier)
          : _SetupBody(notifier: notifier),
    );
  }
}

class _SetupBody extends StatelessWidget {
  const _SetupBody({required this.notifier});

  final WirdController notifier;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIconView(AppIcon.star, size: 20, color: AppColors.mutedGold),
            const SizedBox(width: 8),
            Text('ابدأ وردك اليومي',
                style: AppTypography.ui(AppTypography.titleSize,
                    weight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 6),
        Text('حدد صفحات في اليوم، والتطبيق يمشي معاك بالترتيب لحد ما تختم.',
            style: AppTypography.ui(AppTypography.labelSize,
                color: AppColors.textSecondary, height: 1.6)),
        const SizedBox(height: 12),
        // Four choices across one row: they are the same kind of thing, so
        // they are laid out as one set rather than as a wrap that breaks
        // wherever the text happens to end.
        Text('كام صفحة في اليوم؟',
            style: AppTypography.ui(AppTypography.captionSize,
                color: AppColors.textMuted)),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final pages in [2, 5, 10, 20]) ...[
              Expanded(
                child: ActionChip(
                  label: Center(
                    child: Text(arabicDigits(pages),
                        style: AppTypography.ui(AppTypography.bodySize,
                            weight: FontWeight.w600,
                            color: AppColors.isDark
                                ? AppColors.mutedGreen
                                : AppColors.deepEmerald)),
                  ),
                  backgroundColor: AppColors.cardDark,
                  side: BorderSide(color: AppColors.sand),
                  onPressed: () => notifier.setPlan(pages),
                ),
              ),
              if (pages != 20) const SizedBox(width: 8),
            ],
          ],
        ),
        _FinishDateButton(notifier: notifier),
      ],
    );
  }
}

/// The other way to set the plan: the user gives a date, the app divides the pages.
class _FinishDateButton extends StatelessWidget {
  const _FinishDateButton({required this.notifier});

  final WirdController notifier;

  Future<void> _pick(BuildContext context) async {
    // Pages left come from the user's active khatma when there is one, so the plan
    // and the user's reading position cannot drift apart.
    var pagesLeft = 604;
    try {
      final plans = await KhatmaPrefs().load();
      final active = plans.where((p) => p['isActive'] == true).toList();
      if (active.isNotEmpty) {
        final total = (active.first['totalPages'] as num?)?.toInt() ?? 604;
        final done = (active.first['completedPages'] as num?)?.toInt() ?? 0;
        pagesLeft = (total - done).clamp(1, 604);
      }
    } catch (_) {}
    if (!context.mounted) return;
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: today.add(const Duration(days: 30)),
      firstDate: today.add(const Duration(days: 1)),
      lastDate: today.add(const Duration(days: 365 * 3)),
      helpText: 'أمتى تحب تختم؟',
      cancelText: 'إلغاء',
      confirmText: 'تمام',
    );
    if (picked == null) return;
    await notifier.setPlanForDate(picked, pagesLeft);
  }

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => _pick(context),
      icon: AppIconView(AppIcon.calendar,
          size: 16, color: AppColors.mutedGold),
      label: Text('أو حدد تاريخ الختم',
          style: AppTypography.ui(AppTypography.labelSize,
              color: AppColors.deepEmerald, weight: FontWeight.w600)),
    );
  }
}

class _PlanBody extends StatelessWidget {
  const _PlanBody({required this.state, required this.notifier});

  final WirdState state;
  final WirdController notifier;

  @override
  Widget build(BuildContext context) {
    final next = state.nextStep;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIconView(AppIcon.star, size: 20, color: AppColors.mutedGold),
            const SizedBox(width: 8),
            Text('ورد اليوم',
                style: AppTypography.ui(AppTypography.titleSize,
                    weight: FontWeight.w600)),
            const Spacer(),
            Text('${arabicDigits(state.doneCount)} من ${arabicDigits(wirdSteps.length)}',
                style: AppTypography.ui(AppTypography.labelSize,
                    color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: state.doneCount / wirdSteps.length,
            minHeight: 5,
            backgroundColor: AppColors.sand,
            valueColor: AlwaysStoppedAnimation(AppColors.deepEmerald),
          ),
        ),
        if (state.plan?.finishOn != null) ...[
          const SizedBox(height: 2),
          Row(
            children: [
              AppIconView(AppIcon.star, size: 14, color: AppColors.mutedGold),
              const SizedBox(width: 6),
              Text(
                'باقي ${arabicDigits(state.plan!.daysLeft)} يوم للختمة',
                style: AppTypography.ui(AppTypography.labelSize,
                    color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
        if (state.plan?.finishOn != null) ...[
          const SizedBox(height: 2),
          Row(
            children: [
              AppIconView(AppIcon.star, size: 14, color: AppColors.mutedGold),
              const SizedBox(width: 6),
              Text(
                'باقي ${arabicDigits(state.plan!.daysLeft)} يوم للختمة',
                style: AppTypography.ui(AppTypography.labelSize,
                    color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        for (final step in wirdSteps)
          _StepRow(
            step: step,
            done: state.isDone(step.key),
            isNext: next?.key == step.key,
            pagesLeft: state.pagesLeft,
            onDone: () => notifier.complete(step.key),
            onOpen: () => context.go(step.route),
          ),
        const SizedBox(height: 2),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.step,
    required this.done,
    required this.isNext,
    required this.pagesLeft,
    required this.onDone,
    required this.onOpen,
  });

  final WirdStep step;
  final bool done;
  final bool isNext;
  final int pagesLeft;
  final VoidCallback onDone;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final active = done || isNext;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done
                  ? AppColors.deepEmerald
                  : isNext
                      ? AppColors.deepEmerald
                      : AppColors.warmIvory,
            ),
            alignment: Alignment.center,
            child: AppIconView(
              step.icon,
              size: 19,
              strokeWidth: 1.8,
              color: active ? AppColors.warmIvory : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onOpen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(step.title,
                      style: AppTypography.ui(AppTypography.bodySize,
                          weight: isNext ? FontWeight.w600 : FontWeight.w500,
                          color: done
                              ? AppColors.textSecondary
                              : AppColors.textPrimary)),
                  Text(
                    step.key == 'quran'
                        ? '${arabicDigits(pagesLeft)} صفحة متبقية'
                        : step.detail,
                    style: AppTypography.ui(AppTypography.captionSize,
                        color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          if (done)
            AppIconView(AppIcon.star, size: 15, color: AppColors.mutedGold)
          else if (isNext)
            TextButton(
              onPressed: onDone,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.warmIvory,
                foregroundColor: AppColors.deepEmerald,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                minimumSize: const Size(0, 32),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: AppColors.sand)),
              ),
              child: Text('تم',
                  style: AppTypography.ui(AppTypography.labelSize,
                      weight: FontWeight.w600,
                      color: AppColors.deepEmerald)),
            ),
        ],
      ),
    );
  }
}
