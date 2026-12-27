import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jhijri/jHijri.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../prayer_times/data/cities.dart';
import '../data/city_store.dart';
import '../data/live_location.dart';
import '../data/month_table.dart';

/// Prayer times for the cities the reader keeps, a month at a time.
///
/// Every time on this screen comes from the same calculation the day's own
/// card uses, so a row here and the card on that day can never disagree.
/// إمساكية رمضان: the month's table lives on its own screen, so this is the
/// way in from the place a reader looks for prayer times.
class _ImsakiyyaRow extends StatelessWidget {
  const _ImsakiyyaRow({required this.city});
  final String city;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
        child: GestureDetector(
          onTap: () => context.push('/imsakiyya'),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: BoxDecoration(
              color: AppColors.cardDark,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.deepEmerald.withOpacity(0.16)),
            ),
            child: Row(children: [
              Expanded(
                child: Text('إمساكية رمضان · $city',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 13,
                        color: AppColors.textPrimary)),
              ),
              Text('افتح',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11.5,
                      color: AppColors.mutedGold)),
              const SizedBox(width: 6),
              Icon(Icons.chevron_left, size: 16, color: AppColors.mutedGold),
            ]),
          ),
        ),
      );
}

class CityPrayersScreen extends ConsumerStatefulWidget {
  const CityPrayersScreen({super.key, this.today});

  /// Pinned in tests so a still is the same on every run.
  final DateTime? today;

  @override
  ConsumerState<CityPrayersScreen> createState() => _CityPrayersScreenState();
}

class _CityPrayersScreenState extends ConsumerState<CityPrayersScreen> {
  late DateTime _month = _firstOfMonth(widget.today ?? DateTime.now());
  String? _city;

  static DateTime _firstOfMonth(DateTime d) => DateTime(d.year, d.month);

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(savedCitiesProvider);
    final calc = ref.watch(calcSettingsProvider).valueOrNull ??
        const CalcSettings(
            method: CalculationMethod.egyptian, madhab: Madhab.shafi);
    final cities = saved.valueOrNull ?? const <String>[];
    final active = ref.watch(activeCityProvider);
    // A city he picked by hand wins; otherwise where he actually is, when the
    // app could resolve it; otherwise the city he saved.
    final live = active.valueOrNull;
    final selected = _city != null && cities.contains(_city)
        ? _city!
        : (live?.city.name ?? (cities.isEmpty ? 'القاهرة' : cities.first));
    final city = cityByName(selected) ?? prayerCities.first;
    final rows = monthRows(
      city: city,
      method: calc.method,
      madhab: calc.madhab,
      year: _month.year,
      month: _month.month,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('صلوات المدن')),
      body: Column(
        children: [
          SwitchListTile(
            dense: true,
            title: Text('موقعي الحالي',
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 13.5,
                    color: AppColors.textPrimary)),
            subtitle: Text(
                'المواقيت تتبع المكان اللي إنت فيه. لو مفيش إذن، بنستخدم المدينة المحفوظة.',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11.5,
                    color: AppColors.textSecondary)),
            value: live != null && live.live,
            activeColor: Colors.white,
            activeTrackColor: AppColors.mutedGold,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: AppColors.textSecondary.withOpacity(0.38),
            onChanged: (on) async {
              await setLiveLocation(on);
              ref.invalidate(activeCityProvider);
            },
          ),
          if (live != null && live.note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: Text(live.note!,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11.5,
                      height: 1.6,
                      color: AppColors.mutedGold)),
            ),
          _CityChips(
            cities: cities,
            selected: selected,
            onSelect: (c) => setState(() => _city = c),
            onAdd: () => _openAddCity(context, cities),
          ),
          _ImsakiyyaRow(city: city.name),
          _MonthHeader(
            month: _month,
            onPrev: () => setState(
                () => _month = DateTime(_month.year, _month.month - 1)),
            onNext: () => setState(
                () => _month = DateTime(_month.year, _month.month + 1)),
          ),
          const _TableHeader(),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
              itemCount: rows.length,
              separatorBuilder: (_, __) => Container(
                height: 1,
                color: AppColors.glassBorder.withOpacity(0.6),
              ),
              itemBuilder: (context, i) => _DayRow(
                row: rows[i],
                isToday: _isSameDay(rows[i].date, widget.today ?? DateTime.now()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _openAddCity(BuildContext context, List<String> saved) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddCitySheet(
        saved: saved,
        onPick: (name) async {
          await ref.read(savedCitiesProvider.notifier).add(name);
          if (mounted) setState(() => _city = name);
        },
      ),
    );
  }
}

class _CityChips extends StatelessWidget {
  const _CityChips({
    required this.cities,
    required this.selected,
    required this.onSelect,
    required this.onAdd,
  });

  final List<String> cities;
  final String selected;
  final ValueChanged<String> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 46,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          children: [
            for (final city in cities)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: _Chip(
                  label: city,
                  active: city == selected,
                  onTap: () => onSelect(city),
                ),
              ),
            _Chip(label: 'إضافة مدينة', icon: Icons.add, onTap: onAdd),
          ],
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.onTap,
    this.active = false,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.deepEmerald : AppColors.glassFill,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: active ? AppColors.deepEmerald : AppColors.glassBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon,
                    size: 15,
                    color: active ? AppColors.cream : AppColors.textSecondary),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 13,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    color: active ? AppColors.cream : AppColors.textPrimary),
              ),
            ],
          ),
        ),
      );
}

const _gregorianMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

const _hijriMonths = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى',
  'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
];

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.month,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final hijri = JHijri(fDate: month);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Row(
        children: [
          _Arrow(icon: Icons.chevron_right, onTap: onPrev),
          Expanded(
            child: Column(
              children: [
                Text(
                  '${_gregorianMonths[month.month - 1]} ${arabicDigits(month.year)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary),
                ),
                Text(
                  '${_hijriMonths[hijri.month - 1]} ${arabicDigits(hijri.year)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11.5,
                      color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          _Arrow(icon: Icons.chevron_left, onTap: onNext),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onTap,
        icon: Icon(icon, size: 20, color: AppColors.textSecondary),
        visualDensity: VisualDensity.compact,
      );
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  static const _columns = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Row(
          children: [
            const SizedBox(width: 40, child: _HeadCell('اليوم')),
            for (final c in _columns) Expanded(child: _HeadCell(c)),
          ],
        ),
      );
}

class _HeadCell extends StatelessWidget {
  const _HeadCell(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.mutedGold),
      );
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.row, required this.isToday});

  final DayTimes row;
  final bool isToday;

  static String _time(DateTime t) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final suffix = t.hour < 12 ? 'ص' : 'م';
    return '${arabicDigits(hour)}:${arabicDigits(minute)} $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final hijri = JHijri(fDate: row.date);
    final style = TextStyle(
        fontFamily: AppTypography.arabicUiFontFamily,
        fontSize: 11.5,
        color: isToday ? AppColors.textPrimary : AppColors.textSecondary);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: isToday
          ? BoxDecoration(
              color: AppColors.mutedGold.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            )
          : null,
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Text(arabicDigits(row.date.day),
                    style: style.copyWith(
                        fontWeight:
                            isToday ? FontWeight.w700 : FontWeight.w500)),
                Text(arabicDigits(hijri.day),
                    style: style.copyWith(fontSize: 9.5)),
              ],
            ),
          ),
          for (final t in [row.fajr, row.dhuhr, row.asr, row.maghrib, row.isha])
            Expanded(
              child: Text(
                _time(t),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: style.copyWith(
                    fontWeight: isToday ? FontWeight.w600 : FontWeight.w400),
              ),
            ),
        ],
      ),
    );
  }
}

/// Picking a city from the app's own offline list. Sized to its text, capped at
/// four fifths of the screen.
class _AddCitySheet extends StatefulWidget {
  const _AddCitySheet({required this.saved, required this.onPick});

  final List<String> saved;
  final ValueChanged<String> onPick;

  @override
  State<_AddCitySheet> createState() => _AddCitySheetState();
}

class _AddCitySheetState extends State<_AddCitySheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final available = [
      for (final c in prayerCities)
        if (!widget.saved.contains(c.name) &&
            (_query.trim().isEmpty || c.name.contains(_query.trim())))
          c.name,
    ];
    final maxHeight = MediaQuery.of(context).size.height * 0.8;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: AppColors.parchment,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.sand,
                    borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 14,
                      color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن مدينة',
                    hintStyle: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 13,
                        color: AppColors.textSecondary.withOpacity(0.8)),
                    prefixIcon:
                        AppIconView(AppIcon.search, size: 20, color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.glassFill,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.glassBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.glassBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.mutedGold),
                    ),
                  ),
                ),
              ),
              Flexible(
                child: available.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                        child: Text('لا مدينة بهذا البحث',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 13,
                                color: AppColors.textSecondary)),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                        itemCount: available.length,
                        separatorBuilder: (_, __) => Container(
                            height: 1,
                            color: AppColors.glassBorder.withOpacity(0.6)),
                        itemBuilder: (context, i) => ListTile(
                          dense: true,
                          title: Text(
                            available[i],
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 14,
                                color: AppColors.textPrimary),
                          ),
                          trailing: AppIconView(AppIcon.plus,
                              size: 18, color: AppColors.mutedGold),
                          onTap: () {
                            widget.onPick(available[i]);
                            Navigator.of(context).pop();
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
