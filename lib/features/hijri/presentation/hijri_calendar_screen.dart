import 'package:flutter/material.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/hijri_month.dart';

/// The Hijri month, laid out as a calendar rather than as a list.
///
/// The app already knows today's Hijri date: the adhan screen prints it, the
/// seasons change by it, and the two Eids are read from it. This screen is the
/// month around that date, with the Gregorian day under every Hijri day so a
/// date in a message can be found without arithmetic, and with the occasions
/// and fasting days the calendar actually fixes.
///
/// The calendar is Umm al-Qura, which is what Saudi Arabia and the app's own
/// season code follow. Egypt's sighting can land a day either side of it, and
/// the note under the month says so instead of letting the reader find out.
class HijriCalendarScreen extends StatefulWidget {
  const HijriCalendarScreen({super.key, this.initialDate});

  /// The day the screen opens on. Left null it is today; the stills test pins
  /// it so a render is the same picture every time.
  final DateTime? initialDate;

  @override
  State<HijriCalendarScreen> createState() => _HijriCalendarScreenState();
}

class _HijriCalendarScreenState extends State<HijriCalendarScreen> {
  late DateTime _today;
  late ({int year, int month}) _visible;

  @override
  void initState() {
    super.initState();
    final start = widget.initialDate ?? DateTime.now();
    _today = DateTime.utc(start.year, start.month, start.day);
    _visible = hijriMonthOf(_today);
  }

  void _step(int by) => setState(() => _visible = stepHijriMonth(_visible, by));

  void _backToToday() => setState(() {
        _visible = hijriMonthOf(_today);
      });

  @override
  Widget build(BuildContext context) {
    final days = daysOfHijriMonth(_visible.year, _visible.month);
    final occasions = occasionsOfMonth(_visible.year, _visible.month);
    final isThisMonth =
        _visible.year == hijriMonthOf(_today).year &&
            _visible.month == hijriMonthOf(_today).month;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('التقويم الهجري'),
        actions: [
          if (!isThisMonth)
            TextButton(
              onPressed: _backToToday,
              child: Text('النهارده',
                  style: AppTypography.ui(12.5,
                      color: const Color(0xFFE7C77E))),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _MonthHead(
              year: _visible.year,
              month: _visible.month,
              days: days,
              onPrevious: () => _step(-1),
              onNext: () => _step(1),
            ),
            const SizedBox(height: 6),
            const _WeekdayRow(),
            const SizedBox(height: 4),
            _MonthGrid(days: days, today: _today, onTap: _showDay),
            const SizedBox(height: 22),
            _OccasionList(occasions: occasions, month: _visible.month),
            const SizedBox(height: 18),
            const _SourceNote(),
          ],
        ),
      ),
    );
  }

  void _showDay(HijriDay day) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: _DaySheet(day: day, today: _today),
      ),
    );
  }
}

class _MonthHead extends StatelessWidget {
  const _MonthHead({
    required this.year,
    required this.month,
    required this.days,
    required this.onPrevious,
    required this.onNext,
  });

  final int year;
  final int month;
  final List<HijriDay> days;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final first = days.first.date;
    final last = days.last.date;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          _Arrow(icon: Icons.chevron_right, tooltip: 'الشهر السابق', onTap: onPrevious),
          Expanded(
            child: Column(
              children: [
                Text(
                  hijriMonthNames[month - 1],
                  style: AppTypography.arabicTitle(fontSize: 26, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${arabicDigits(year)} ه',
                  style: AppTypography.ui(12.5,
                      weight: FontWeight.w500, color: AppColors.mutedGold),
                ),
                const SizedBox(height: 4),
                Text(
                  '${arabicDigits(first.day)} ${_gregorianMonth(first.month)} – '
                  '${arabicDigits(last.day)} ${_gregorianMonth(last.month)}',
                  style: AppTypography.ui(11.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          _Arrow(icon: Icons.chevron_left, tooltip: 'الشهر الجاي', onTap: onNext),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 22),
      color: AppColors.textSecondary,
    );
  }
}

class _WeekdayRow extends StatelessWidget {
  const _WeekdayRow();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            for (final name in hijriWeekdayNames)
              Expanded(
                child: Center(
                  child: Text(
                    name.replaceAll('ال', ''),
                    style: AppTypography.ui(10.5,
                        weight: FontWeight.w500, color: AppColors.textMuted),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Container(height: 0.8, color: AppColors.borderLight),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.days, required this.today, required this.onTap});

  final List<HijriDay> days;
  final DateTime today;
  final ValueChanged<HijriDay> onTap;

  @override
  Widget build(BuildContext context) {
    final leading = weekdayColumn(days.first.date);
    final cells = <Widget>[
      for (var i = 0; i < leading; i++) const SizedBox.shrink(),
      for (final day in days)
        _DayCell(
          key: ValueKey('hijri-day-${day.day}'),
          day: day,
          isToday: day.date == today,
          occasion: occasionOn(day.month, day.day),
          onTap: () => onTap(day),
        ),
    ];
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.82,
      mainAxisSpacing: 2,
      crossAxisSpacing: 2,
      children: cells,
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.isToday,
    required this.occasion,
    required this.onTap,
  });

  final HijriDay day;
  final bool isToday;
  final String? occasion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final marked = occasion != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Center(
        child: Container(
          width: 44,
          height: 44,
          decoration: isToday
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.mutedGold, width: 1.1),
                  color: AppColors.goldGlow,
                )
              : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
            Text(
              arabicDigits(day.day),
              style: AppTypography.ui(14,
                  weight: isToday ? FontWeight.w600 : FontWeight.w400,
                  color: isToday ? AppColors.deepEmerald : AppColors.textPrimary,
                  height: 1.2),
            ),
            const SizedBox(height: 1),
            Text(
              arabicDigits(day.date.day),
              style: AppTypography.ui(9.5, color: AppColors.textSecondary, height: 1.1),
            ),
            const SizedBox(height: 3),
            Container(
              width: 3,
              height: 3,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: marked ? AppColors.mutedGold : Colors.transparent,
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OccasionList extends StatelessWidget {
  const _OccasionList({required this.occasions, required this.month});

  final List<HijriOccasion> occasions;
  final int month;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('مناسبات الشهر',
            style: AppTypography.ui(13,
                weight: FontWeight.w600, color: AppColors.textPrimary)),
        const SizedBox(height: 6),
        Container(height: 0.8, color: AppColors.borderLight),
        if (occasions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              'الشهر ده مفيهوش مناسبة ثابتة، غير الأيام البيض اللي بتتكرر كل شهر.',
              style: AppTypography.ui(12.5, color: AppColors.textSecondary),
            ),
          ),
        for (final occasion in occasions) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    arabicDigits(occasion.dayLabel),
                    style: AppTypography.ui(12,
                        weight: FontWeight.w500, color: AppColors.mutedGold),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(occasion.title,
                          style: AppTypography.ui(14.5, color: AppColors.textPrimary)),
                      if (occasion.note != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(occasion.note!,
                              style: AppTypography.ui(11.5, color: AppColors.textMuted)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(height: 0.6, color: AppColors.divider),
        ],
      ],
    );
  }
}

class _SourceNote extends StatelessWidget {
  const _SourceNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 14, color: AppColors.textMuted),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            'التقويم على حساب أم القرى، اللي التطبيق بيحسب بيه رمضان والعيدين. '
            'رؤية الهلال عندنا في مصر ممكن تفرق يوم قبله أو بعده، فاتأكد من دار '
            'الإفتاء في بداية الشهر.',
            style: AppTypography.ui(11, color: AppColors.textMuted, height: 1.5),
          ),
        ),
      ],
    );
  }
}

class _DaySheet extends StatelessWidget {
  const _DaySheet({required this.day, required this.today});

  final HijriDay day;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final occasion = occasionOn(day.month, day.day);
    final fasting = fastingNoteOn(day.month, day.day);
    final isToday = day.date == today;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              isToday ? 'النهارده' : day.weekdayName,
              textAlign: TextAlign.center,
              style: AppTypography.ui(11.5,
                  weight: FontWeight.w500, color: AppColors.mutedGold),
            ),
            const SizedBox(height: 6),
            Text(
              '${arabicDigits(day.day)} ${day.monthName} ${arabicDigits(day.year)} ه',
              textAlign: TextAlign.center,
              style: AppTypography.arabicTitle(fontSize: 22, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              '${day.weekdayName} ${arabicDigits(day.date.day)} '
              '${_gregorianMonth(day.date.month)} ${arabicDigits(day.date.year)}',
              textAlign: TextAlign.center,
              style: AppTypography.ui(12.5, color: AppColors.textSecondary),
            ),
            if (occasion != null) ...[
              const SizedBox(height: 18),
              Container(height: 0.8, color: AppColors.borderLight),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.star_outline, size: 16, color: AppColors.mutedGold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(occasion,
                        style: AppTypography.ui(14.5, color: AppColors.textPrimary)),
                  ),
                ],
              ),
            ],
            if (fasting != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.nightlight_outlined,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(fasting,
                        style: AppTypography.ui(13, color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

const List<String> _gregorianMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String _gregorianMonth(int month) => _gregorianMonths[month - 1];
