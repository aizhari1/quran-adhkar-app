import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Every reminder the app has armed, when each will next fire, and whether the
/// phone is actually holding the alarm.
///
/// The reminders were only ever armed when their own switch was touched, and a
/// new install leaves the system with no alarms at all. A switch reading «on»
/// then means nothing. This screen puts the two facts side by side — the time
/// the reminder will next fire, and how many alarms the phone holds for it — so
/// a dead reminder can be seen instead of waited for.
class RemindersScheduleScreen extends StatefulWidget {
  const RemindersScheduleScreen({super.key, this.loader});

  /// Where the list comes from. The app reads it from the notification service;
  /// a still hands in a fixed list, because the plugin that answers it only
  /// exists on a phone.
  final Future<(bool, List<ScheduledReminder>)> Function()? loader;

  @override
  State<RemindersScheduleScreen> createState() =>
      _RemindersScheduleScreenState();
}

class _RemindersScheduleScreenState extends State<RemindersScheduleScreen> {
  bool _loading = true;
  bool _globalOn = true;
  bool _rearming = false;
  List<ScheduledReminder> _reminders = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<(bool, List<ScheduledReminder>)> _fromPhone() async {
    final prefs = await SharedPreferences.getInstance();
    final list = await NotificationService().scheduledReminders();
    return (prefs.getBool('settings_notif') ?? true, list);
  }

  Future<void> _load() async {
    final (on, list) = await (widget.loader ?? _fromPhone)();
    if (!mounted) return;
    setState(() {
      _globalOn = on;
      _reminders = list;
      _loading = false;
    });
  }

  Future<void> _rearm() async {
    setState(() => _rearming = true);
    final service = NotificationService();
    await service.scheduleSalawat();
    await service.resyncAll();
    if (!mounted) return;
    setState(() => _rearming = false);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppBar(
        title: Text(
          'الإشعارات المجدولة',
          style: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily, fontSize: 16),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                if (!_globalOn)
                  _Note(
                    text: 'الإشعارات مقفولة من إعدادات التطبيق، فمفيش تذكير '
                        'بيوصل خالص لحد ما تفتحها.',
                    warn: true,
                  ),
                for (final reminder in _reminders)
                  _ReminderCard(reminder: reminder, now: now),
                const SizedBox(height: 6),
                _Note(
                  text: 'الوقت محسوب من نفس القاعدة اللي بيتظبط بيها المنبّه، '
                      'وعدد المنبّهات من الموبايل نفسه. تذكيرات الأذان والصلاة '
                      'بيظبطها التطبيق على الموبايل من إعدادات الأذان.',
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _rearming ? null : _rearm,
                  icon: const Icon(Icons.alarm_add, size: 18),
                  label: Text(_rearming ? 'بينضبط…' : 'أعِد ضبط المنبّهات'),
                ),
              ],
            ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.reminder, required this.now});

  final ScheduledReminder reminder;
  final DateTime now;

  String _time(DateTime at) {
    final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final minute = at.minute.toString().padLeft(2, '0');
    final suffix = at.hour < 12 ? 'ص' : 'م';
    final sameDay =
        at.year == now.year && at.month == now.month && at.day == now.day;
    final day = sameDay
        ? 'النهاردة'
        : (at.difference(now).inHours < 24 ? 'بكرة' : '${at.day}/${at.month}');
    return '$day ${arabicDigits(hour)}:${arabicDigits(minute)} $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final next = reminder.next;
    final stateColour =
        reminder.dead ? AppColors.mutedGold : AppColors.textSecondary;
    final line = !reminder.enabled
        ? null
        : reminder.dead
            ? 'مفيش منبّه محجوز على الموبايل — التذكير مش هيوصل'
            : next == null
                ? 'الموبايل حاجز ${arabicDigits(reminder.alarms)} منبّه'
                : '${_time(next)} · ${arabicDigits(reminder.alarms)} منبّه';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  reminder.title,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: reminder.enabled
                          ? AppColors.textPrimary
                          : AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: reminder.enabled
                      ? AppColors.deepEmerald
                      : AppColors.glassFill,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  reminder.enabled ? 'شغّال' : 'مقفول',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 10.5,
                      color: reminder.enabled
                          ? AppColors.cream
                          : AppColors.textSecondary),
                ),
              ),
            ],
          ),
          if (line != null) ...[
            const SizedBox(height: 5),
            Text(
              line,
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12,
                  height: 1.6,
                  color: stateColour),
            ),
          ],
          if (reminder.note != null) ...[
            const SizedBox(height: 2),
            Text(
              reminder.note!,
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11,
                  color: AppColors.mutedGold),
            ),
          ],
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.warn = false});

  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: 11.5,
            height: 1.7,
            color: warn ? AppColors.deepEmerald : AppColors.textSecondary),
      ),
    );
  }
}
