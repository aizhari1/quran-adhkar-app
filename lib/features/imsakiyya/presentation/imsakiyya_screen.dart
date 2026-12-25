/// The month's imsakiyya: when suhoor ends and when the fast is broken, for
/// every day of the month, in the city the reader already chose.
///
/// The times are not a second calculation. They come from `monthRows`, the same
/// function the month table and the day's own prayer card use — same
/// coordinates, same method, same madhab — so the imsakiyya cannot disagree
/// with the prayer times on the same phone. Imsak is fajr; iftar is maghrib.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../city_prayers/data/city_store.dart';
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
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = widget.year ?? now.year;
    _month = widget.month ?? now.month;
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
      ..writeln('إمساكية $city — ${arabicDigits(_month)}/${arabicDigits(_year)}')
      ..writeln('الإمساك · الإفطار');
    for (final row in rows) {
      buffer.writeln('${arabicDigits(row.date.day)}  '
          '${_clock(row.fajr)}  ${_clock(row.maghrib)}');
    }
    buffer.writeln('من تطبيق مدكر');
    await SharePlus.instance.share(ShareParams(text: buffer.toString()));
  }

  @override
  Widget build(BuildContext context) {
    final cities = ref.watch(savedCitiesProvider);
    final settings = ref.watch(calcSettingsProvider);
    final cityName = cities.valueOrNull?.isNotEmpty == true
        ? cities.value!.first
        : 'القاهرة';
    final city = cityByName(cityName) ?? prayerCities.first;
    return Scaffold(
      appBar: AppBar(
        title: Text('إمساكية ${arabicDigits(_month)}',
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily, fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'مشاركة',
            icon: const Icon(Icons.ios_share, size: 20),
            onPressed: settings.valueOrNull == null
                ? null
                : () => _share(
                      monthRows(
                        city: city,
                        method: settings.value!.method,
                        madhab: settings.value!.madhab,
                        year: _year,
                        month: _month,
                      ),
                      city.name,
                    ),
          ),
        ],
      ),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('تعذّر حساب المواقيت')),
        data: (calc) {
          final rows = monthRows(
            city: city,
            method: calc.method,
            madhab: calc.madhab,
            year: _year,
            month: _month,
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text('${city.name} · الإمساك هو الفجر، والإفطار هو المغرب',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 10),
              Row(
                children: [
                  _cell('اليوم', head: true),
                  _cell('الإمساك', head: true),
                  _cell('الإفطار', head: true),
                ],
              ),
              const Divider(height: 12),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      _cell(arabicDigits(row.date.day)),
                      _cell(_clock(row.fajr)),
                      _cell(_clock(row.maghrib)),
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
