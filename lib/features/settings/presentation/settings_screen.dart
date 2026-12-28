import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/app_version.dart';
import '../../../core/notifications/reminder_sound.dart';
import '../../../core/seasonal/season.dart';
import 'seasonal_theming_tile.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/notifications/notification_service.dart';
import '../../quran/data/tafsir_repository.dart';
import '../data/adhan_voices.dart';
import '../data/ayah_overlay.dart';
import '../data/settings_prefs.dart';
import '../../../core/notifications/adhkar_times.dart';
import 'adhan_settings_screen.dart';
import 'reminders_schedule_screen.dart';

class AppSettingsState {
  final String languageCode;
  final ThemeMode themeMode;
  final double quranFontSize;
  final String calculationMethod;
  final String asrMethod;
  final bool notificationsEnabled;
  final bool morningAdhkarEnabled;
  final bool eveningAdhkarEnabled;
  final bool widgetAutoProgress;

  /// Seasons are on by default: the app should mark Ramadan without being asked
  /// to, and one row in settings turns the whole thing off.
  final bool seasonalTheming;

  const AppSettingsState({
    this.languageCode = 'ar',
    this.themeMode = ThemeMode.system,
    this.quranFontSize = 24,
    this.calculationMethod = 'egyptian',
    this.asrMethod = 'shafi',
    this.notificationsEnabled = true,
    this.morningAdhkarEnabled = true,
    this.eveningAdhkarEnabled = true,
    this.widgetAutoProgress = true,
    this.seasonalTheming = true,
  });

  AppSettingsState copyWith({
    String? languageCode,
    ThemeMode? themeMode,
    double? quranFontSize,
    String? calculationMethod,
    String? asrMethod,
    bool? notificationsEnabled,
    bool? morningAdhkarEnabled,
    bool? eveningAdhkarEnabled,
    bool? widgetAutoProgress,
    bool? seasonalTheming,
  }) {
    return AppSettingsState(
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      quranFontSize: quranFontSize ?? this.quranFontSize,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      asrMethod: asrMethod ?? this.asrMethod,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      morningAdhkarEnabled: morningAdhkarEnabled ?? this.morningAdhkarEnabled,
      eveningAdhkarEnabled: eveningAdhkarEnabled ?? this.eveningAdhkarEnabled,
      widgetAutoProgress: widgetAutoProgress ?? this.widgetAutoProgress,
      seasonalTheming: seasonalTheming ?? this.seasonalTheming,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettingsState> {
  AppSettingsNotifier(this._prefs, this._notifications)
      : super(const AppSettingsState()) {
    _load();
  }

  final SettingsPrefs _prefs;
  final NotificationService _notifications;

  Future<void> _load() async {
    state = await _prefs.load();
    await _syncNotifications();
  }

  Future<void> _persist() => _prefs.save(state);

  /// Rebuilds the adhkar schedule from the computed prayer times, used when a
  /// manual time is removed.
  Future<void> resyncAdhkar() => _syncNotifications();

  Future<void> _syncNotifications() async {
    if (!state.notificationsEnabled) {
      await _notifications.cancelAdhkar();
      return;
    }
    await _notifications.scheduleDailyAdhkar(
      morningEnabled: state.morningAdhkarEnabled,
      eveningEnabled: state.eveningAdhkarEnabled,
    );
  }

  void setLanguage(String code) {
    state = state.copyWith(languageCode: code);
    _persist();
  }

  void setSeasonalTheming(bool value) {
    state = state.copyWith(seasonalTheming: value);
    _persist();
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    _persist();
  }

  void setFontSize(double size) {
    state = state.copyWith(quranFontSize: size.clamp(16, 40));
    _persist();
  }

  Future<void> setCalculationMethod(String method) async {
    state = state.copyWith(calculationMethod: method);
    await _persist();
    await syncAdhkarTimes();
  }

  Future<void> setAsrMethod(String method) async {
    state = state.copyWith(asrMethod: method);
    await _persist();
    await syncAdhkarTimes();
  }

  Future<void> setNotifications(bool v) async {
    state = state.copyWith(notificationsEnabled: v);
    await _persist();
    await refreshNativePrayerSchedule();
    await _syncNotifications();
  }

  void setMorningAdhkar(bool v) {
    state = state.copyWith(morningAdhkarEnabled: v);
    _persist();
    _syncNotifications();
  }

  void setEveningAdhkar(bool v) {
    state = state.copyWith(eveningAdhkarEnabled: v);
    _persist();
    _syncNotifications();
  }

  void setWidgetAutoProgress(bool v) {
    state = state.copyWith(widgetAutoProgress: v);
    _persist();
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettingsState>((ref) {
  return AppSettingsNotifier(
    ref.watch(settingsPrefsProvider),
    ref.watch(notificationServiceProvider),
  );
});

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appSettingsProvider);
    final n = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
        children: [
          _SectionHeader('المظهر واللغة'),
          _SettingsTile(
            title: 'اللغة',
            subtitle: _langLabel(s.languageCode),
            onTap: () => _pickLanguage(context, n, s.languageCode),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.glassBorder),
              ),
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('حجم خط المصحف',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary)),
                      const Spacer(),
                      Text(arabicDigits(s.quranFontSize.round()),
                          style: TextStyle(
                              fontSize: 13, color: AppColors.mutedGold)),
                    ],
                  ),
                  Slider(
                    value: s.quranFontSize,
                    min: 16,
                    max: 40,
                    divisions: 12,
                    label: arabicDigits(s.quranFontSize.round()),
                    activeColor: AppColors.mutedGoldLight,
                    onChanged: n.setFontSize,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          _SectionHeader('مواقيت الصلاة'),
          _SettingsTile(
            title: 'طريقة الحساب',
            subtitle: _methodLabel(s.calculationMethod),
            onTap: () => _pickMethod(context, n, s.calculationMethod),
          ),
          _SettingsTile(
            title: 'مذهب العصر',
            subtitle:
                s.asrMethod == 'hanafi' ? 'حنفي' : 'شافعي / مالكي / حنبلي',
            onTap: () => _pickAsr(context, n, s.asrMethod),
          ),
          const SizedBox(height: 6),
          // Two sections called «المظهر» read as one section cut in half. The
          // first one is the language and the print; this one is how the app
          // itself looks.
          _SectionHeader('وضع العرض'),
          _AppearanceTiles(
            mode: s.themeMode,
            onPick: n.setThemeMode,
          ),
          SeasonalThemingTile(
            value: s.seasonalTheming,
            onChanged: n.setSeasonalTheming,
          ),
          const SizedBox(height: 6),
          _SectionHeader('الإشعارات والأذكار'),
          SwitchListTile(
            title: const Text('تفعيل الإشعارات'),
            value: s.notificationsEnabled,
            activeColor: AppColors.mutedGoldLight,
            onChanged: n.setNotifications,
          ),
          _AdhkarSlotTile(
            title: 'تذكير أذكار الصباح',
            id: 2500,
            slot: 'fajr',
            overrideKey: 'adhkar_morning_override',
            hourKey: 'adhkar_morning_hour',
            minuteKey: 'adhkar_morning_minute',
            defaultHour: 5,
            enabled: s.morningAdhkarEnabled,
            onToggle: s.notificationsEnabled ? n.setMorningAdhkar : null,
            onReschedule: n.resyncAdhkar,
          ),
          _AdhkarSlotTile(
            title: 'تذكير أذكار المساء',
            id: 2501,
            slot: 'asr',
            overrideKey: 'adhkar_evening_override',
            hourKey: 'adhkar_evening_hour',
            minuteKey: 'adhkar_evening_minute',
            defaultHour: 17,
            enabled: s.eveningAdhkarEnabled,
            onToggle: s.notificationsEnabled ? n.setEveningAdhkar : null,
            onReschedule: n.resyncAdhkar,
          ),
          const _TafsirSetting(),
          const _AyahOverlayTile(),
          const _WirdReminderTile(),
          const _VoiceTiles(),
          const _SalawatTile(),
          ListTile(
            title: const Text('الإشعارات المجدولة'),
            subtitle: const Text('كل تذكير وقته الجاي، وهل الموبايل حاجزه'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const RemindersScheduleScreen())),
          ),
          ListTile(
            title: const Text('الأذان'),
            subtitle: const Text('الجاهزية، الموقع، وتنبيه كل صلاة'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const AdhanSettingsScreen())),
          ),
          const _AdhanSoundTile(),
          const _ReminderSoundTile(),
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
            _PrayerAdvanceTile(globallyEnabled: s.notificationsEnabled),
            _DuhaTile(globallyEnabled: s.notificationsEnabled),
          ListTile(
            title: const Text('الأذان في وقته (أوبو)'),
            subtitle: const Text('التشغيل التلقائي والبطارية، مرة واحدة'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => context.push('/oppopermissions'),
          ),
          ListTile(
            title: const Text('حجب المحتوى'),
            subtitle: const Text('فلتر على مستوى التليفون، في كل التطبيقات'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => context.push('/contentfilter'),
          ),
          ListTile(
            title: const Text('سلسلة الأيام'),
            subtitle: const Text('الورد والتسبيح، والأيام اللي فاتت'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => context.push('/streak'),
          ),
          ListTile(
            title: const Text('الودجت على الشاشة'),
            subtitle: const Text('المسبحة والآية والمواقيت، بضغطة'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => context.push('/widgets'),
          ),
          SwitchListTile(
            title: const Text('تقدم تلقائي في الودجت'),
            subtitle: const Text('بعد الضغط على «قرأت الآية»'),
            value: s.widgetAutoProgress,
            activeColor: AppColors.mutedGoldLight,
            onChanged: n.setWidgetAutoProgress,
          ),
          const SizedBox(height: 6),
          _SectionHeader('حول'),
          const ListTile(
            title: Text('سياسة الخصوصية'),
            trailing: Icon(Icons.chevron_right),
          ),
          ListTile(
            title: const Text('حول التطبيق'),
            subtitle: Text('مدكر · $kAppBuildLabel'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => context.push('/about'),
          ),
          ListTile(
            title: const Text('اختبار الإشعار'),
            subtitle: const Text('إرسال إشعار تجريبي الآن'),
            trailing: const Icon(Icons.notifications_active_outlined),
            onTap: () async {
              await ref
                  .read(notificationServiceProvider)
                  .showTestNotification();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم إرسال إشعار تجريبي')),
                );
              }
            },
          ),
          const SizedBox(height: 24),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'الإعدادات تُحفظ محلياً وتبقى بعد إغلاق التطبيق.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  String _langLabel(String code) {
    const map = {
      'ar': 'العربية',
      'en': 'English',
      'fr': 'Français',
      'tr': 'Türkçe',
      'id': 'Indonesia',
      'ur': 'اردو',
      'bn': 'বাংলা',
      'ms': 'Melayu',
    };
    return map[code] ?? code;
  }

  String _methodLabel(String m) {
    const map = {
      'egyptian': 'الهيئة المصرية',
      'muslim_world_league': 'رابطة العالم الإسلامي',
      'karachi': 'جامعة العلوم كراتشي',
      'umm_al_qura': 'أم القرى',
      'north_america': 'إسنا',
    };
    return map[m] ?? m;
  }

  void _pickLanguage(
      BuildContext context, AppSettingsNotifier n, String current) {
    final options = {
      'ar': 'العربية',
      'en': 'English',
      'fr': 'Français',
      'tr': 'Türkçe',
      'id': 'Indonesia',
      'ur': 'اردو',
      'bn': 'বাংলা',
      'ms': 'Melayu',
    };
    _showPicker(context, 'اللغة', options, current, n.setLanguage);
  }

  void _pickMethod(
      BuildContext context, AppSettingsNotifier n, String current) {
    final options = {
      'egyptian': 'الهيئة المصرية',
      'muslim_world_league': 'رابطة العالم الإسلامي',
      'karachi': 'جامعة العلوم كراتشي',
      'umm_al_qura': 'أم القرى',
      'north_america': 'إسنا',
    };
    _showPicker(
        context, 'طريقة الحساب', options, current, n.setCalculationMethod);
  }

  void _pickAsr(BuildContext context, AppSettingsNotifier n, String current) {
    _showPicker(
      context,
      'مذهب العصر',
      {
        'shafi': 'شافعي / مالكي / حنبلي',
        'hanafi': 'حنفي',
      },
      current,
      n.setAsrMethod,
    );
  }

  void _showPicker(
    BuildContext context,
    String title,
    Map<String, String> options,
    String current,
    void Function(String) onSelect,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                title,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
            ),
            ...options.entries.map(
              (e) => ListTile(
                title: Text(e.value),
                trailing: e.key == current
                    ? Icon(Icons.check, color: AppColors.mutedGoldLight)
                    : null,
                onTap: () {
                  onSelect(e.key);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 18, 6, 8),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: AppColors.mutedGold,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 1,
              color: AppColors.mutedGold.withOpacity(0.22),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.glassBorder),
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          title: Text(title,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          subtitle: Text(subtitle,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          trailing: AppIconView(AppIcon.chevron,
              size: 16, color: AppColors.mutedGold, strokeWidth: 1.6),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _PrayerAdvanceTile extends StatefulWidget {
  const _PrayerAdvanceTile({required this.globallyEnabled});
  final bool globallyEnabled;

  @override
  State<_PrayerAdvanceTile> createState() => _PrayerAdvanceTileState();
}

class _PrayerAdvanceTileState extends State<_PrayerAdvanceTile> {
  static const _key = 'prayer_advance_enabled';
  static const _minutesKey = 'prayer_advance_minutes';
  static const _choices = [10, 15, 20, 30, 45, 60];
  bool _enabled = false;
  int _minutes = 15;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted)
        setState(() {
          _enabled = prefs.getBool(_key) ?? false;
          final m = prefs.getInt(_minutesKey) ?? 15;
          _minutes = _choices.contains(m) ? m : 15;
          _busy = false;
        });
    });
  }

  Future<void> _toggle(bool enabled) async {
    setState(() => _busy = true);
    try {
      if (enabled && !await NotificationService().requestPermission()) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('اسمح بالإشعارات عشان التذكير يشتغل')));
        return;
      }
      final p = await SharedPreferences.getInstance();
      await p.setBool(_key, enabled);
      if (enabled) {
        await syncAdhkarTimes();
      } else {
        await refreshNativePrayerSchedule();
      }
      if (mounted) setState(() => _enabled = enabled);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('مقدرناش نحدّث تذكير الصلاة')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickMinutes() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in _choices)
              ListTile(
                title: Text('قبل الصلاة بـ$m دقيقة'),
                trailing: m == _minutes
                    ? Icon(Icons.check, color: AppColors.mutedGold, size: 18)
                    : null,
                onTap: () => Navigator.of(context).pop(m),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    final p = await SharedPreferences.getInstance();
    await p.setInt(_minutesKey, picked);
    await refreshNativePrayerSchedule();
    if (mounted) setState(() => _minutes = picked);
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          SwitchListTile(
            title: Text('تذكير قبل الصلاة بـ$_minutes دقيقة'),
            subtitle: Text(widget.globallyEnabled
                ? 'للصلوات اللي اخترتها في إعدادات الأذان. ممكن يوصل متأخر حسب إعدادات الموبايل.'
                : 'فعّل الإشعارات من الإعدادات الأول.'),
            value: _enabled && widget.globallyEnabled,
            onChanged: _busy || !widget.globallyEnabled ? null : _toggle,
          ),
          if (_enabled)
            ListTile(
              title: const Text('مدة التذكير'),
              subtitle: Text('$_minutes دقيقة قبل الصلاة'),
              trailing: const Icon(Icons.chevron_left),
              onTap: _pickMinutes,
            ),
        ],
      );
}

/// صلاة الضحى: a reminder inside the app's own window, from a set time after
/// sunrise until dhuhr. It is not an adhan and it never plays one.
class _DuhaTile extends StatefulWidget {
  const _DuhaTile({required this.globallyEnabled});
  final bool globallyEnabled;

  @override
  State<_DuhaTile> createState() => _DuhaTileState();
}

class _DuhaTileState extends State<_DuhaTile> {
  static const _key = 'duha_reminder_enabled';
  static const _minutesKey = 'duha_after_sunrise_minutes';
  static const _choices = [20, 30, 45, 60, 90];
  bool _on = false;
  int _minutes = 30;
  bool _busy = true;
  bool _needsPermission = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted)
        setState(() {
          _on = p.getBool(_key) ?? false;
          final m = p.getInt(_minutesKey) ?? 30;
          _minutes = _choices.contains(m) ? m : 30;
          _busy = false;
        });
    });
  }

  Future<void> _toggle(bool on) async {
    setState(() => _busy = true);
    try {
      if (on) {
        final allowed = await NotificationService().requestPermission();
        if (!allowed) {
          // A switch that refuses silently reads as a broken switch: say what
          // is missing and offer the screen that fixes it.
          if (mounted) {
            setState(() {
              _needsPermission = true;
              _busy = false;
            });
          }
          return;
        }
      }
      final p = await SharedPreferences.getInstance();
      await p.setBool(_key, on);
      await refreshNativePrayerSchedule();
      if (mounted)
        setState(() {
          _on = on;
          _needsPermission = false;
        });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickMinutes() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in _choices)
              ListTile(
                title: Text('بعد الشروق بـ$m دقيقة'),
                trailing: m == _minutes
                    ? Icon(Icons.check, color: AppColors.mutedGold, size: 18)
                    : null,
                onTap: () => Navigator.of(context).pop(m),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    final p = await SharedPreferences.getInstance();
    await p.setInt(_minutesKey, picked);
    await refreshNativePrayerSchedule();
    if (mounted) setState(() => _minutes = picked);
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          SwitchListTile(
            title: const Text('تذكير صلاة الضحى'),
            subtitle: Text(widget.globallyEnabled
                ? 'إشعار بعد الشروق بـ$_minutes دقيقة، وبيتجاهل نفسه لو الوقت عدّى الظهر.'
                : 'الإشعارات مقفولة للتطبيق. افتحها من الزرار اللي تحت.'),
            value: _on,
            onChanged: _busy ? null : _toggle,
          ),
          if (_needsPermission || !widget.globallyEnabled)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(children: [
                Expanded(
                  child: Text('التذكير محتاج إذن الإشعارات، وهو مقفول للتطبيق دلوقتي.',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 12,
                          height: 1.6,
                          color: AppColors.mutedGold)),
                ),
                TextButton(
                  onPressed: () async {
                    await WakeGrants.openNotificationSettings();
                    if (mounted) setState(() => _needsPermission = true);
                  },
                  child: const Text('افتح الإعداد'),
                ),
              ]),
            ),
          if (_on)
            ListTile(
              title: const Text('وقت التذكير'),
              subtitle: Text('بعد الشروق بـ$_minutes دقيقة'),
              trailing: const Icon(Icons.chevron_left),
              onTap: _pickMinutes,
            ),
        ],
      );
}

/// Where the adhan sound lives. The subtitle names the voice that will play,
/// so the choice is visible without opening the screen.
class _AdhanSoundTile extends StatefulWidget {
  const _AdhanSoundTile();

  @override
  State<_AdhanSoundTile> createState() => _AdhanSoundTileState();
}

class _AdhanSoundTileState extends State<_AdhanSoundTile> {
  String _subtitle = 'مقفول';

  @override
  void initState() {
    super.initState();
    AdhanPrefs.read().then((p) {
      if (!mounted) return;
      setState(() => _subtitle =
          p.master ? 'بيتشغّل — ${voiceById(p.voice).name}' : 'مقفول');
    });
  }

  @override
  Widget build(BuildContext context) => ListTile(
        title: const Text('صوت الأذان'),
        subtitle: Text(_subtitle),
        trailing: const Icon(Icons.chevron_left),
        onTap: () => context.push('/adhanvoices'),
      );
}

class _VoiceTiles extends ConsumerStatefulWidget {
  const _VoiceTiles();

  @override
  ConsumerState<_VoiceTiles> createState() => _VoiceTilesState();
}

class _VoiceTilesState extends ConsumerState<_VoiceTiles> {
  bool _on = true;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _on = p.getBool('voice_enabled') ?? true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.read(notificationServiceProvider);
    final allowed = ref.watch(appSettingsProvider).notificationsEnabled;
    return Column(children: [
      SwitchListTile(
        title: const Text('أذكار صوتية متنوعة'),
        subtitle: const Text('كل ٣ ساعات من ٩ صباحاً إلى ٩ مساءً'),
        value: _on,
        onChanged: allowed
            ? (v) async {
                setState(() => _on = v);
                final p = await SharedPreferences.getInstance();
                await p.setBool('voice_enabled', v);
                await service.scheduleVoice();
              }
            : null,
      ),
      ListTile(
        title: const Text('جرّب الذكر الصوتي'),
        trailing: const Icon(Icons.volume_up),
        onTap: service.testVoice,
      ),
    ]);
  }
}

/// الصلاة على النبي كل ربع ساعة: off unless the user turns it on.
///
/// A sound every quarter of an hour is not something to switch on for anyone,
/// so the switch starts off and stays off until the user says otherwise. The slots are
/// scheduled with the OS (see NotificationService.scheduleSalawat), which is why
/// they survive the app being killed.
class _SalawatTile extends ConsumerStatefulWidget {
  const _SalawatTile();

  @override
  ConsumerState<_SalawatTile> createState() => _SalawatTileState();
}

class _SalawatTileState extends ConsumerState<_SalawatTile> {
  bool _on = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _on = p.getBool('salawat_15_enabled') ?? false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.read(notificationServiceProvider);
    final allowed = ref.watch(appSettingsProvider).notificationsEnabled;
    return Column(children: [
      SwitchListTile(
        title: const Text('الصلاة على النبي كل ربع ساعة'),
        subtitle: const Text('تذكير صوتي بتسجيلك، ٩٦ مرة في اليوم'),
        value: _on,
        onChanged: allowed
            ? (v) async {
                if (v && !await service.requestPermission()) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('اسمح بالإشعارات عشان التذكير يشتغل')));
                  }
                  return;
                }
                setState(() => _on = v);
                await service.setSalawatEnabled(v);
              }
            : null,
      ),
      if (_on) _QuietHours(service: service),
      ListTile(
        title: const Text('جرّب التذكير'),
        trailing: const Icon(Icons.volume_up),
        onTap: service.testSalawat,
      ),
    ]);
  }
}

/// The window the quarter-hour reminder stays quiet in: on by default, 23:00
/// to 06:00, and both ends move.
class _QuietHours extends StatefulWidget {
  const _QuietHours({required this.service});
  final NotificationService service;

  @override
  State<_QuietHours> createState() => _QuietHoursState();
}

class _QuietHoursState extends State<_QuietHours> {
  bool _on = true;
  int _start = NotificationService.defaultQuietStart;
  int _end = NotificationService.defaultQuietEnd;

  @override
  void initState() {
    super.initState();
    NotificationService.quietHours().then((v) {
      if (mounted) {
        setState(() {
          _on = v.$1;
          _start = v.$2;
          _end = v.$3;
        });
      }
    });
  }

  static String _label(int minutes) =>
      '${arabicDigits(minutes ~/ 60).padLeft(2, '٠')}:'
      '${arabicDigits(minutes % 60).padLeft(2, '٠')}';

  Future<void> _save({bool? on, int? start, int? end}) async {
    final p = await SharedPreferences.getInstance();
    final nextOn = on ?? _on;
    final nextStart = start ?? _start;
    final nextEnd = end ?? _end;
    await p.setBool(NotificationService.quietOnKey, nextOn);
    await p.setInt(NotificationService.quietStartKey, nextStart);
    await p.setInt(NotificationService.quietEndKey, nextEnd);
    if (!mounted) return;
    setState(() {
      _on = nextOn;
      _start = nextStart;
      _end = nextEnd;
    });
    await widget.service.scheduleSalawat();
  }

  Future<void> _pick({required bool isStart}) async {
    final current = isStart ? _start : _end;
    final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60));
    if (picked == null) return;
    await _save(
        start: isStart ? picked.hour * 60 + picked.minute : null,
        end: isStart ? null : picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        SwitchListTile(
          title: const Text('ساعات هادئة'),
          subtitle: Text('مفيش تذكير من ${_label(_start)} إلى ${_label(_end)}'),
          value: _on,
          onChanged: (v) => _save(on: v),
        ),
        if (_on)
          Row(children: [
            const SizedBox(width: 16),
            TextButton(
                onPressed: () => _pick(isStart: true),
                child: Text('من ${_label(_start)}')),
            TextButton(
                onPressed: () => _pick(isStart: false),
                child: Text('إلى ${_label(_end)}')),
          ]),
      ]);
}

/// The wird reminder: one time the user picks, stored locally, and scheduled as a
/// repeating daily alarm. Kept beside the adhkar reminders because it is the
/// same promise: the app tells the user when the next thing is due.
class _WirdReminderTile extends StatefulWidget {
  const _WirdReminderTile();

  @override
  State<_WirdReminderTile> createState() => _WirdReminderTileState();
}

class _WirdReminderTileState extends State<_WirdReminderTile> {
  static const _onKey = 'wird_reminder_on';
  static const _hourKey = 'wird_reminder_hour';
  static const _minuteKey = 'wird_reminder_minute';

  bool _on = false;
  TimeOfDay _time = const TimeOfDay(hour: 20, minute: 0);

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _on = p.getBool(_onKey) ?? false;
        _time = TimeOfDay(
          hour: p.getInt(_hourKey) ?? 20,
          minute: p.getInt(_minuteKey) ?? 0,
        );
      });
    });
  }

  Future<void> _apply() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_onKey, _on);
    await p.setInt(_hourKey, _time.hour);
    await p.setInt(_minuteKey, _time.minute);
    if (_on) {
      await NotificationService().scheduleWirdDaily(_time.hour, _time.minute);
    } else {
      await NotificationService().cancelWird();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('تذكير الورد اليومي'),
          subtitle: Text(_on
              ? 'كل يوم ${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}'
              : 'من غير تذكير'),
          value: _on,
          activeColor: AppColors.mutedGoldLight,
          onChanged: (v) async {
            if (v) {
              final ok = await NotificationService().requestPermission();
              if (!ok) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('الإشعارات مقفولة من إعدادات التليفون')));
                return;
              }
            }
            if (!mounted) return;
            setState(() => _on = v);
            _apply();
          },
        ),
        if (_on)
          ListTile(
            title: const Text('وقت التذكير'),
            trailing: TextButton(
              onPressed: () async {
                final picked =
                    await showTimePicker(context: context, initialTime: _time);
                if (picked == null) return;
                setState(() => _time = picked);
                _apply();
              },
              child: Text(
                  '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}'),
            ),
          ),
      ],
    );
  }
}

/// An adhkar reminder tied to the prayer it belongs to: the morning set at fajr,
/// the evening set at asr, from the user's own computed times. The user can move a slot by
/// hand, and the tile says which time it is actually on.
class _AdhkarSlotTile extends StatefulWidget {
  const _AdhkarSlotTile({
    required this.title,
    required this.id,
    required this.slot,
    required this.overrideKey,
    required this.hourKey,
    required this.minuteKey,
    required this.defaultHour,
    required this.enabled,
    required this.onToggle,
    required this.onReschedule,
  });

  final String title;
  final int id;
  final String slot; // 'fajr' or 'asr'
  final String overrideKey;
  final String hourKey;
  final String minuteKey;
  final int defaultHour;
  final bool enabled;
  final ValueChanged<bool>? onToggle;
  final Future<void> Function() onReschedule;

  @override
  State<_AdhkarSlotTile> createState() => _AdhkarSlotTileState();
}

class _AdhkarSlotTileState extends State<_AdhkarSlotTile> {
  bool _override = false;
  int _hour = 7;
  int _minute = 0;
  String _prayerLabel = '';
  String _city = '';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final p = await SharedPreferences.getInstance();
    final prayers = p.getString('widget_prayers');
    String label = '';
    if (prayers != null) {
      try {
        final list = jsonDecode(prayers) as List<dynamic>;
        final wanted = widget.slot == 'fajr' ? 'الفجر' : 'العصر';
        final now = DateTime.now().millisecondsSinceEpoch;
        for (final item in list) {
          final map = item as Map<String, dynamic>;
          final t = map['t'] as int;
          if (map['n'] == wanted && t > now) {
            final d = DateTime.fromMillisecondsSinceEpoch(t);
            final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
            final m = d.minute.toString().padLeft(2, '0');
            final suffix = d.hour < 12 ? 'ص' : 'م';
            label = '$wanted ${arabicDigits(h)}:${arabicDigits(m)} $suffix';
            break;
          }
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _override = p.getBool(widget.overrideKey) ?? false;
      _hour = p.getInt(widget.hourKey) ?? widget.defaultHour;
      _minute = p.getInt(widget.minuteKey) ?? 0;
      _prayerLabel = label;
      _city = p.getString('adhkar_times_city') ?? '';
    });
  }

  String get _label =>
      '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}';

  Future<void> _pick() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
    );
    if (picked == null) return;
    final p = await SharedPreferences.getInstance();
    await p.setBool(widget.overrideKey, true);
    await p.setInt(widget.hourKey, picked.hour);
    await p.setInt(widget.minuteKey, picked.minute);
    await NotificationService().scheduleAdhkarPicked(
      widget.id,
      widget.title.replaceFirst('تذكير ', ''),
      'اضغط لتفتح ${widget.title.replaceFirst('تذكير ', '')}',
      picked.hour,
      picked.minute,
      route: widget.slot == 'fajr' ? '/adhkar?set=morning' : '/adhkar?set=evening',
    );
    await _refresh();
  }

  Future<void> _clearOverride() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(widget.overrideKey, false);
    await widget.onReschedule();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = _override
        ? 'كل يوم $_label'
        : _prayerLabel.isEmpty
            ? 'مع ${widget.slot == 'fajr' ? 'الفجر' : 'العصر'}'
            : 'مع $_prayerLabel';
    return Column(
      children: [
        SwitchListTile(
          title: Text(widget.title),
          subtitle: Text(
            _city.isEmpty || _override
                ? subtitle
                : '$subtitle • المواقيت محسوبة على $_city',
            style: AppTypography.ui(AppTypography.captionSize,
                color: AppColors.textSecondary),
          ),
          value: widget.enabled,
          activeColor: AppColors.mutedGoldLight,
          onChanged: widget.onToggle == null
              ? null
              : (v) async {
                  if (v) {
                    final ok = await NotificationService().requestPermission();
                    if (!ok) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content:
                              Text('الإشعارات مقفولة من إعدادات التليفون')));
                      return;
                    }
                    widget.onToggle!(v);
                    await widget.onReschedule();
                    await _refresh();
                    return;
                  }
                  widget.onToggle!(v);
                },
        ),
        if (widget.enabled)
          ListTile(
            dense: true,
            title: Text(_override ? 'الوقت اليدوي' : 'عدّل الوقت',
                style: AppTypography.ui(AppTypography.labelSize,
                    color: AppColors.textSecondary)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_override)
                  TextButton(
                      onPressed: _clearOverride,
                      child: const Text('رجّع للصلاة')),
                TextButton(onPressed: _pick, child: Text(_override ? _label : 'اختار')),
              ],
            ),
          ),
      ],
    );
  }
}

/// An adhkar reminder tied to the prayer it belongs to: the morning set at fajr,
/// the evening set at asr, from the user's own computed times. The user can move a slot by
/// hand, and the tile says which time it is actually on.


/// Which tafsir the reading block shows, or none. The same choice lives on the
/// ayah screen itself; this is for setting it without opening an ayah.
class _TafsirSetting extends StatefulWidget {
  const _TafsirSetting();

  @override
  State<_TafsirSetting> createState() => _TafsirSettingState();
}

class _TafsirSettingState extends State<_TafsirSetting> {
  TafsirSource _source = TafsirSource.muyassar;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _source = parseTafsirSource(p.getString(tafsirSourceKey)));
    });
  }

  Future<void> _pick(TafsirSource source) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(tafsirSourceKey, tafsirSourceId(source));
    if (mounted) setState(() => _source = source);
  }

  String get _label {
    switch (_source) {
      case TafsirSource.muyassar:
        return 'الميسر';
      case TafsirSource.ibnKathir:
        return 'ابن كثير';
      case TafsirSource.off:
        return 'مخفي';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: const Text('التفسير تحت الآية'),
      subtitle: Text(_label,
          style: AppTypography.ui(AppTypography.captionSize,
              color: AppColors.textSecondary)),
      trailing: PopupMenuButton<TafsirSource>(
        onSelected: _pick,
        color: AppColors.cardDark,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child:
              AppIconView(AppIcon.more, size: 18, color: AppColors.textMuted),
        ),
        itemBuilder: (context) => const [
          PopupMenuItem(value: TafsirSource.muyassar, child: Text('الميسر')),
          PopupMenuItem(value: TafsirSource.ibnKathir, child: Text('ابن كثير')),
          PopupMenuItem(value: TafsirSource.off, child: Text('إخفاء')),
        ],
      ),
    );
  }
}



class _AppearanceTiles extends StatelessWidget {
  const _AppearanceTiles({required this.mode, required this.onPick});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onPick;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          for (final entry in const {
            ThemeMode.system: 'تلقائي',
            ThemeMode.light: 'فاتح',
            ThemeMode.dark: 'غامق',
          }.entries)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: InkWell(
                  onTap: () => onPick(entry.key),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: mode == entry.key
                          ? AppColors.deepEmerald
                          : AppColors.cardDark,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.sand),
                    ),
                    child: Text(
                      entry.value,
                      style: AppTypography.ui(AppTypography.labelSize,
                          weight: FontWeight.w600,
                          color: mode == entry.key
                              ? AppColors.textOnEmerald
                              : AppColors.textPrimary),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AyahOverlayTile extends StatefulWidget {
  const _AyahOverlayTile();

  @override
  State<_AyahOverlayTile> createState() => _AyahOverlayTileState();
}


class _AyahOverlayTileState extends State<_AyahOverlayTile>
    with WidgetsBindingObserver {
  bool _on = false;
  bool _canDraw = false;
  bool _batteryOk = true;
  String _report = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back from the system's "draw over other apps" screen is the only
  /// way the grant can change, so the state is re-read on every resume.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    // The service writes from the native side, so the cached copy is stale.
    await p.reload();
    final canDraw = await AyahOverlay.canDraw();
    final battery = await AyahOverlay.ignoringBattery();
    if (!mounted) return;
    setState(() {
      _report = _describe(p);
      _on = p.getBool('ayah_overlay_on') ?? false;
      _canDraw = canDraw;
      _batteryOk = battery;
    });
  }

  String _describe(SharedPreferences p) {
    String when(String key) {
      final ms = p.getInt(key);
      if (ms == null) return 'لسه محصلش';
      final t = DateTime.fromMillisecondsSinceEpoch(ms);
      final clock = '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
      return arabicDigits('${t.day}/${t.month} $clock');
    }

    final problem = p.getString('overlay_error');
    return 'الخدمة اشتغلت: ${when('overlay_alive')}\n'
        'آخر فتح قفل وصلها: ${when('overlay_unlock')}\n'
        'آخر ظهور للكارت: ${when('overlay_shown')}'
        '${problem == null ? '' : '\nالمشكلة: $problem'}';
  }

  /// The card cannot be drawn without this grant, and the service fails
  /// silently when it is missing, so it is asked for before the switch moves.
  Future<bool> _ensurePermission() async {
    if (_canDraw) return true;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('محتاج تصريح واحد'),
        content: const Text(
            'عشان الآية تظهر فوق الشاشة بعد ما تفتح الموبايل، لازم تسمح '
            'للتطبيق إنه يرسم فوق التطبيقات التانية. هنفتحلك الإعدادات، '
            'شغّل الخيار وبعدين ارجع.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('مش دلوقتي'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('افتح الإعدادات'),
          ),
        ],
      ),
    );
    if (proceed != true) return false;
    await AyahOverlay.requestOverlay();
    // The user is away in the system screen now; the resume handler picks the
    // answer up and the switch only then moves.
    return false;
  }

  Future<void> _toggle(bool value) async {
    if (value) {
      final allowed = await _ensurePermission();
      if (!allowed) return;
      if (!_batteryOk) {
        if (!mounted) return;
        final battery = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('خلّي التطبيق شغال في الخلفية'),
            content: const Text(
                'لو النظام قيّد التطبيق في الخلفية، الخدمة بتتوقف والآية مش '
                'هتظهر. اختار «مش مقيّد» أو «بدون قيود» للتطبيق من إعدادات '
                'البطارية.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('بعدين'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('افتح الإعدادات'),
              ),
            ],
          ),
        );
        if (battery == true) await AyahOverlay.requestBattery();
      }
    }
    await AyahOverlay.setEnabled(value);
    if (!mounted) return;
    setState(() => _on = value);
    if (value && !_canDraw) {
      _say('الميزة اتسجلت، بس محتاجة التصريح عشان تظهر.');
    }
  }

  Future<void> _test() async {
    if (!_canDraw) {
      // Ask for the grant instead of only refusing: the card cannot be drawn
      // without it, and a refusal he cannot act on is a dead end.
      await AyahOverlay.requestOverlay();
      if (!mounted) return;
      final can = await AyahOverlay.canDraw();
      if (mounted) setState(() => _canDraw = can);
      if (!can) {
        _say('الكارت محتاج تصريح «الرسم فوق التطبيقات». افتحه من الزرار اللي تحت.');
        return;
      }
    }
    await AyahOverlay.test();
  }

  void _say(String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('آية عند فتح الشاشة'),
          subtitle: Text(_canDraw
              ? 'الآية وتفسيرها كل ما تفتح القفل'
              : 'محتاج تصريح «الرسم فوق التطبيقات» عشان يشتغل'),
          value: _on,
          activeColor: AppColors.mutedGoldLight,
          onChanged: _toggle,
        ),
        if (!_canDraw)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Row(children: [
              Expanded(
                child: Text(
                    'كارت الآية مش هيظهر غير لما تدّي تصريح «الرسم فوق التطبيقات». '
                    'لو الزرار رمادي: معلومات التطبيق ← ⋮ ← السماح بالإعدادات المقيّدة.',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12,
                        height: 1.6,
                        color: AppColors.mutedGold)),
              ),
              TextButton(
                onPressed: () async {
                  await AyahOverlay.requestOverlay();
                  if (!mounted) return;
                  final can = await AyahOverlay.canDraw();
                  if (mounted) setState(() => _canDraw = can);
                },
                child: const Text('افتح التصريح'),
              ),
            ]),
          ),
        ListTile(
          dense: true,
          title: const Text('جرّب دلوقتي'),
          subtitle: const Text('يعرض الكارت على طول من غير ما تقفل الشاشة'),
          trailing: const Icon(Icons.play_circle_outline),
          onTap: () async {
            await _test();
            await Future<void>.delayed(const Duration(seconds: 2));
            if (mounted) await _load();
          },
        ),
        if (_on)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(_report,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      height: 1.8,
                      color: AppColors.textSecondary)),
            ),
          ),
        const Divider(height: 24),
        ListTile(
          dense: true,
          title: const Text('تصاريح المنبّه'),
          subtitle: const Text(
              'المنبّه الدقيق، شاشة الأذان فوق التطبيقات، البطارية، والتشغيل التلقائي'),
          trailing: const Icon(Icons.chevron_left),
          onTap: () => context.push('/grants'),
        ),
      ],
    );
  }
}

/// «صوت التذكير»: what the adhkar and khatma reminders sound like. Android
/// fixes a channel's sound when the channel is made, so each choice is its own
/// channel and changing it reschedules the reminders onto the new one.
class _ReminderSoundTile extends ConsumerStatefulWidget {
  const _ReminderSoundTile();

  @override
  ConsumerState<_ReminderSoundTile> createState() => _ReminderSoundTileState();
}

class _ReminderSoundTileState extends ConsumerState<_ReminderSoundTile> {
  ReminderSound? _sound;

  @override
  void initState() {
    super.initState();
    NotificationService().reminderSound().then((s) {
      if (mounted) setState(() => _sound = s);
    });
  }

  Future<void> _pick() async {
    final current = _sound;
    final chosen = await showModalBottomSheet<ReminderSound>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Text('صوت التذكير',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            for (final sound in reminderSounds)
              RadioListTile<String>(
                value: sound.id,
                groupValue: current?.id,
                title: Text(sound.label,
                    style: const TextStyle(fontSize: 14)),
                activeColor: AppColors.deepEmerald,
                onChanged: (_) => Navigator.of(ctx).pop(sound),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    final service = NotificationService();
    await service.setReminderSound(chosen.id);
    // The old channel keeps its sound for ever; the reminders move to the new
    // one now rather than at the next schedule change.
    await ref.read(appSettingsProvider.notifier).resyncAdhkar();
    if (mounted) setState(() => _sound = chosen);
  }

  @override
  Widget build(BuildContext context) => ListTile(
        title: const Text('صوت التذكير'),
        subtitle: Text(_sound?.label ?? 'نغمة الموبايل'),
        trailing: const Icon(Icons.chevron_left),
        onTap: _pick,
      );
}
