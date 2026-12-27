/// The month's imsakiyya: when suhoor ends and when the fast is broken, for
/// every day of the month, in the city the reader already chose.
///
/// The times are not a second calculation. They come from `monthRows`, the same
/// function the month table and the day's own prayer card use — same
/// coordinates, same method, same madhab — so the imsakiyya cannot disagree
/// with the prayer times on the same phone. Imsak is fajr; iftar is maghrib.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../city_prayers/data/city_store.dart';
import '../../../core/notifications/adhkar_times.dart';
import '../../hijri/data/hijri_month.dart';
import '../../city_prayers/data/month_table.dart';
import '../../prayer_times/data/cities.dart';

class ImsakiyyaScreen extends ConsumerStatefulWidget {
  const ImsakiyyaScreen({super.key, this.year, this.month});

  /// Left null the screen opens on the current month; the stills test pins it.
  final int? year;
  final int? month;

  @override
  ConsumerState<ImsakiyyaScreen> createState() => _ImsakiyyaScreenState();
}

class _ImsakiyyaScreenState extends ConsumerState<ImsakiyyaScreen> {
  /// The Ramadan he is fasting now, or the next one when this year's has
  /// passed. A month number is never used to pick it: Ramadan is Hijri month
  /// nine, and that is what decides.
  late final int _hijriYear;
  late final List<HijriDay> _days;
  bool _imsakAlert = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _readImsakAlert();
  }

  Future<void> _readImsakAlert() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _imsakAlert = prefs.getBool('imsak_alert') ?? false);
  }

  Future<void> _setImsakAlert(bool on) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('imsak_alert', on);
    if (!mounted) return;
    setState(() => _imsakAlert = on);
    // The alarm itself is native: ask it to reschedule with the new setting.
    await refreshNativePrayerSchedule();
  }

  @override
  void initState() {
    super.initState();
    final today = widget.year == null || widget.month == null
        ? DateTime.now()
        : DateTime(widget.year!, widget.month!, 1);
    final here = hijriMonthOf(today);
    final ramadanYear = here.month <= 9 ? here.year : here.year + 1;
    _hijriYear = ramadanYear;
    _days = daysOfHijriMonth(ramadanYear, 9);
  }

  /// The same 12-hour clock the prayer times use, so the imsakiyya and the
  /// day's own card read alike.
  String _clock(DateTime t) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    return '${arabicDigits(hour)}:${arabicDigits(minute)} '
        '${t.hour < 12 ? 'ص' : 'م'}';
  }

  Future<void> _share(List<DayTimes> rows, String city) async {
    final buffer = StringBuffer()
      ..writeln('إمساكية رمضان ${arabicDigits(_hijriYear)} — $city')
      ..writeln('رمضان · التاريخ · الإمساك · الإفطار');
    for (var i = 0; i < _days.length && i < rows.length; i++) {
      final day = _days[i];
      final row = rows[i];
      buffer.writeln('${arabicDigits(day.day)}  '
          '${arabicDigits(row.date.day)}/${arabicDigits(row.date.month)}  '
          '${_clock(row.fajr)}  ${_clock(row.maghrib)}');
    }
    buffer.writeln('من تطبيق مدكر');
    await SharePlus.instance.share(ShareParams(text: buffer.toString()));
  }

  /// The prayer times for every Ramadan day. A Ramadan can straddle two
  /// Gregorian months, so both are asked for and looked up by date — the times
  /// still come from `monthRows`, the same calculation as the prayer screen.
  List<DayTimes> _rowsFor(PrayerCity city, CalcSettings calc) {
    final byDate = <String, DayTimes>{};
    for (final day in _days) {
      final key = '${day.date.year}-${day.date.month}';
      if (byDate.containsKey(key)) continue;
      for (final row in monthRows(
        city: city,
        method: calc.method,
        madhab: calc.madhab,
        year: day.date.year,
        month: day.date.month,
      )) {
        byDate['${row.date.year}-${row.date.month}-${row.date.day}'] = row;
      }
    }
    return [
      for (final day in _days)
        byDate['${day.date.year}-${day.date.month}-${day.date.day}']!,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(activeCityProvider);
    final settings = ref.watch(calcSettingsProvider);
    final city = active.valueOrNull?.city ??
        cityByName('القاهرة') ??
        prayerCities.first;
    final note = active.valueOrNull?.note;
    return Scaffold(
      appBar: AppBar(
        title: Text('إمساكية رمضان ${arabicDigits(_hijriYear)}',
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily, fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'مشاركة',
            icon: const AppIconView(AppIcon.share, size: 20),
            onPressed: settings.valueOrNull == null
                ? null
                : () => _share(
                      _rowsFor(city, settings.value!), city.name),
          ),
        ],
      ),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('تعذّر حساب المواقيت')),
        data: (calc) {
          final rows = _rowsFor(city, calc);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                  '${city.name} · الإمساك هو الفجر، والإفطار هو المغرب',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      color: AppColors.textSecondary)),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(note,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 11.5,
                          height: 1.6,
                          color: AppColors.mutedGold)),
                ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('تنبيه الإمساك',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 13.5,
                        color: AppColors.textPrimary)),
                subtitle: Text('إشعار عند الفجر، منفصل عن الأذان',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 11.5,
                        color: AppColors.textSecondary)),
                value: _imsakAlert,
                activeColor: Colors.white,
                activeTrackColor: AppColors.mutedGold,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: AppColors.textSecondary.withOpacity(0.38),
                onChanged: _setImsakAlert,
              ),
              const Divider(height: 20),
              Row(
                children: [
                  _cell('رمضان', head: true),
                  _cell('التاريخ', head: true),
                  _cell('الإمساك', head: true),
                  _cell('الإفطار', head: true),
                ],
              ),
              const Divider(height: 12),
              for (var i = 0; i < rows.length && i < _days.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      _cell(arabicDigits(_days[i].day)),
                      _cell('${arabicDigits(_days[i].date.day)}/'
                          '${arabicDigits(_days[i].date.month)}'),
                      _cell(_clock(rows[i].fajr)),
                      _cell(_clock(rows[i].maghrib)),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _cell(String value, {bool head = false}) => Expanded(
        child: Text(value,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: head ? 11.5 : 13,
                fontWeight: head ? FontWeight.w600 : FontWeight.w400,
                color: head ? AppColors.mutedGold : AppColors.textPrimary)),
      );
}
