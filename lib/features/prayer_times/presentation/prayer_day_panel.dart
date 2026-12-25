import 'dart:async';
import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/expressive.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_icons.dart';
import '../../settings/data/adhan_voices.dart';
import '../data/prayed_store.dart';
import 'prayer_mark_sheet.dart';

class PrayerDayPanel extends StatefulWidget {
  const PrayerDayPanel(
      {super.key,
      required this.today,
      required this.tomorrow,
      required this.date,
      required this.city,
      required this.onDateChange,
      this.timeZone});
  final PrayerTimes today;
  final PrayerTimes tomorrow;
  final DateTime date;
  final String city;

  /// The city's own zone, so a city abroad is read on its own clock.
  final String? timeZone;
  final ValueChanged<DateTime> onDateChange;
  @override
  State<PrayerDayPanel> createState() => _PrayerDayPanelState();
}

class _PrayerDayPanelState extends State<PrayerDayPanel> {
  static const _names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
  // الظهر and العصر are both daylight prayers but not the same mark: the noon
  // sun stands, the afternoon sun has reached the horizon.
  static const _icons = [
    AppIcon.sunrise,
    AppIcon.sun,
    AppIcon.sunLow,
    AppIcon.mosqueDoor,
    AppIcon.moon
  ];
  DateTime _now = DateTime.now();
  final _muted = <int>{};
  final _done = <String>{};
  late final Timer _timer;
  bool _ready = false;
  String get _day =>
      '${widget.date.year}-${widget.date.month}-${widget.date.day}';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      if (!DateUtils.isSameDay(_now, now)) widget.onDateChange(now);
      setState(() => _now = now);
    });
    _load();
  }

  @override
  void didUpdateWidget(PrayerDayPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!DateUtils.isSameDay(oldWidget.date, widget.date)) _load();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final prayed = await const PrayedStore().read(widget.date);
    if (!mounted) return;
    setState(() {
      _muted.clear();
      for (var i = 0; i < adhanPrayers.length; i++) {
        if (p.getBool('adhan_on_${adhanPrayers[i][0]}') == false) _muted.add(i);
      }
      _done
        ..clear()
        ..addAll(prayed);
      _ready = true;
    });
  }

  /// A prayer that is not marked yet is marked with this one tap, as before.
  /// A prayer that is already marked opens the edit sheet instead of quietly
  /// taking the mark away: correcting a record should not mean removing it and
  /// putting it back.
  Future<void> _mark(int index) async {
    final key = adhanPrayers[index][0];
    final time = [widget.today.fajr, widget.today.dhuhr, widget.today.asr,
        widget.today.maghrib, widget.today.isha][index];
    if (_done.contains(key)) {
      final wants = await showPrayerMarkSheet(
        context,
        name: _names[index],
        time: time,
        prayed: true,
        timeZone: widget.timeZone,
      );
      if (wants == null) return;
      final next = await const PrayedStore().set(widget.date, key, wants);
      if (!mounted) return;
      setState(() {
        _done
          ..clear()
          ..addAll(next);
      });
      return;
    }
    final next = await const PrayedStore().set(widget.date, key, true);
    if (!mounted) return;
    setState(() {
      _done
        ..clear()
        ..addAll(next);
    });
  }

  Future<void> _toggleSound(int index) async {
    final on = _muted.contains(index);
    setState(() {
      if (on) {
        _muted.remove(index);
      } else {
        _muted.add(index);
      }
    });
    await AdhanPrefs.setPrayer(adhanPrayers[index][0], on);
    try {
      await const MethodChannel('athkar/overlay')
          .invokeMethod<void>('refreshAdhan');
    } on MissingPluginException {/* Web preview has no native prayer alarm. */}
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.today;
    final times = [t.fajr, t.dhuhr, t.asr, t.maghrib, t.isha];
    final next = times.indexWhere((p) => p.isAfter(_now));
    final nextIndex = next < 0 ? 0 : next;
    final nextTime = next < 0 ? widget.tomorrow.fajr : times[next];
    final remaining = nextTime.difference(_now);
    final night = widget.tomorrow.fajr.difference(t.maghrib);
    final midnight = t.maghrib.add(night ~/ 2);
    final lastThird = t.maghrib.add(night * 2 ~/ 3);
    final number = remaining.inSeconds.clamp(0, 86399).toInt();
    String two(int n) => n.toString().padLeft(2, '0');
    // The time left, not a clock face: hours unpadded, and no hours at all
    // under the hour, so it reads «٣٤:٣١» and never «٠٥:٣٨:١٦» or «٠:٣٤:٣١».
    final clock = number < 3600
        ? '\u2066${arabicDigits('${two(number ~/ 60 % 60)}:${two(number % 60)}')}\u2069'
        : '\u2066${arabicDigits('${number ~/ 3600}:${two(number ~/ 60 % 60)}:${two(number % 60)}')}\u2069';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
          height: 255,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x40E7CB94)),
            gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Ex.greenDeep, Color(0xFF1A2B16)]),
          ),
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _PrayerArc(nextIndex))),
            PositionedDirectional(
                top: 16,
                start: 17,
                end: 17,
                child: Text('${widget.city} · ${formatDateArabic(widget.date)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFFE3CFAC)))),
            Align(
                alignment: const Alignment(0, .49),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(next < 0 ? 'الصلاة القادمة غدًا' : 'الصلاة القادمة',
                      style: const TextStyle(
                          color: Color(0xFFD8DFD9), fontSize: 13)),
                  Text(_names[nextIndex],
                      style: const TextStyle(
                          color: Color(0xFFFFF0DA),
                          fontSize: 36,
                          fontWeight: FontWeight.w700,
                          height: 1.4)),
                  DecoratedBox(
                      decoration: BoxDecoration(
                          color: const Color(0xFF16250F),
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(color: const Color(0x50E7CB94))),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          child: Text('${formatTimeArabic(nextTime, timeZone: widget.timeZone)} · $clock',
                              style: const TextStyle(
                                  color: Color(0xFFE7CB94),
                                  fontWeight: FontWeight.w600)))),
                ])),
          ])),
      const SizedBox(height: 12),
      _glass(Column(children: [
        Row(children: [
          for (var i = 0; i < times.length; i++)
            Expanded(
                child: Container(
              decoration: BoxDecoration(
                  color: i == next
                      ? AppColors.mutedGold.withOpacity(.11)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14)),
              child: Column(children: [
                const SizedBox(height: 9),
                AppIconView(_icons[i], color: AppColors.mutedGold, size: 22),
                const SizedBox(height: 5),
                Text(_names[i],
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600)),
                Text(formatTimeArabic(times[i], timeZone: widget.timeZone),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: _muted.contains(i)
                        ? 'تشغيل أذان ${_names[i]}'
                        : 'كتم أذان ${_names[i]}',
                    onPressed: _ready ? () => _toggleSound(i) : null,
                    icon: Icon(
                        _muted.contains(i)
                            ? Icons.volume_off_outlined
                            : Icons.volume_up_outlined,
                        color: AppColors.mutedGold,
                        size: 17)),
                IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: _done.contains(adhanPrayers[i][0])
                        ? 'عدّل تسجيل ${_names[i]}'
                        : 'سجّل صلاة ${_names[i]}',
                    onPressed: _ready ? () => _mark(i) : null,
                    icon: Icon(
                        _done.contains(adhanPrayers[i][0])
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: AppColors.mutedGold,
                        size: 21)),
              ]),
            ))
        ]),
        const SizedBox(height: 7),
        Text('علّم على الصلاة بعد ما تصلّيها',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        const SizedBox(height: 2),
        // The count on its own line, away from the separator: ٥ and ٠ are both
        // circles in this face, and «٠ · ٥» read as three zeros at 11px.
        Text('${arabicDigits(_done.length)} من ٥ اليوم',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: AppColors.mutedGold,
                fontSize: 13,
                fontWeight: FontWeight.w700)),
      ])),
      const SizedBox(height: 12),
      if (night > Duration.zero)
        _glass(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('الثلث الأخير من الليل',
              style: TextStyle(
                  color: AppColors.mutedGold,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Text('يبدأ ${formatTimeArabic(lastThird, timeZone: widget.timeZone)}',
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: Text('الشروق ${formatTimeArabic(t.sunrise, timeZone: widget.timeZone)}',
                    style: const TextStyle(fontSize: 11))),
            Expanded(
                child: Text('منتصف الليل ${formatTimeArabic(midnight, timeZone: widget.timeZone)}',
                    style: const TextStyle(fontSize: 11))),
          ]),
        ])),
    ]);
  }

  Widget _glass(Widget child) => Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
          color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
          border: Border.all(color: AppColors.glassBorder),
          borderRadius: BorderRadius.circular(22)),
      child: child);
}

class _PrayerArc extends CustomPainter {
  const _PrayerArc(this.selected);
  final int selected;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .86);
    final r = size.width * .43;
    final h = size.height * .62;
    Offset point(double angle) =>
        center + Offset(math.cos(angle) * r, -math.sin(angle) * h);
    final line = Paint()
      ..color = const Color(0x73AFC2BF)
      ..strokeWidth = 1.45
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < 55; i += 2) {
      canvas.drawLine(
          point(i / 56 * math.pi), point((i + 1) / 56 * math.pi), line);
    }
    for (var i = 0; i < 5; i++) {
      final spot = point((.04 + .23 * i) * math.pi);
      if (i == selected)
        canvas.drawCircle(spot, 10, Paint()..color = const Color(0x40E7CB94));
      canvas.drawCircle(spot, i == selected ? 5.2 : 3.5,
          Paint()..color = const Color(0xFFE7CB94));
      if (i != selected)
        canvas.drawCircle(spot, 2.4, Paint()..color = const Color(0xFF16250F));
      final label = TextPainter(
          text: TextSpan(
            text: _PrayerDayPanelState._names[i],
            style: TextStyle(
                // Named explicitly: an arc label with no family falls back to
                // whatever the device calls default, and on a runner with no
                // Arabic fallback it paints as empty boxes.
                fontFamily: AppTypography.arabicUiFontFamily,
                color: i == selected
                    ? const Color(0xFFFFE1A5)
                    : const Color(0xFFCFD8D4),
                fontSize: 11,
                fontWeight: i == selected ? FontWeight.w700 : FontWeight.w400),
          ),
          textDirection: TextDirection.rtl)
        ..layout();
      label.paint(
          canvas,
          Offset(
              (spot.dx - label.width / 2)
                  .clamp(6, size.width - label.width - 6),
              spot.dy - 24));
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(_PrayerArc oldDelegate) =>
      oldDelegate.selected != selected;
}
