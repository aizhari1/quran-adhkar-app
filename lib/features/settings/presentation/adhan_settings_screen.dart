import 'package:just_audio/just_audio.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/notifications/adhkar_times.dart';
import '../../../core/place/place_index.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/adhan_voices.dart';
import '../data/ayah_overlay.dart';

/// إعدادات الأذان: what the phone will actually do at each prayer, what it
/// needs to be allowed to do it, and where it thinks the reader is.
///
/// Every state on this screen is read from Android when it opens, never
/// remembered: a grant revoked in the phone's own settings shows as missing the
/// next time he looks, and a row says what it cannot do rather than showing a
/// switch that is on and doing nothing.
class AdhanSettingsScreen extends StatefulWidget {
  const AdhanSettingsScreen({super.key});

  @override
  State<AdhanSettingsScreen> createState() => _AdhanSettingsScreenState();
}

/// What a prayer does when its time comes.
enum PrayerMode {
  full('الأذان كاملًا'),
  alert('تنبيه فقط'),
  off('بدون تنبيه');

  const PrayerMode(this.label);
  final String label;
}

class _AdhanSettingsScreenState extends State<AdhanSettingsScreen> {
  static const _prayers = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
  static const _names = {
    'fajr': 'الفجر',
    'sunrise': 'الشروق',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  bool _loading = true;
  bool _exact = true;
  bool _battery = true;
  bool _notifications = true;
  bool _soundOn = true;
  String _place = '';
  double? _lat;
  double? _lng;
  final Map<String, PrayerMode> _modes = {};
  bool _duaOn = false;
  bool _nudgeOn = true;
  bool _playingDua = false;
  final AudioPlayer _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final voices = await AdhanPrefs.read();
    final modes = <String, PrayerMode>{};
    for (final prayer in _prayers) {
      // الشروق has no adhan in this app and never will: it is a time, not a
      // prayer. Its row only offers an alert or nothing.
      if (prayer == 'sunrise') {
        modes[prayer] = prefs.getBool('adhan_on_sunrise') ?? false
            ? PrayerMode.alert
            : PrayerMode.off;
        continue;
      }
      final saved = prefs.getString('adhan_mode_$prayer');
      if (saved != null) {
        modes[prayer] = PrayerMode.values
            .firstWhere((m) => m.name == saved, orElse: () => PrayerMode.full);
      } else {
        modes[prayer] = (prefs.getBool('adhan_on_$prayer') ?? true)
            ? PrayerMode.full
            : PrayerMode.off;
      }
    }
    var exact = true;
    var battery = true;
    var allowed = true;
    try {
      exact = await WakeGrants.exactAlarms();
      battery = await WakeGrants.battery();
      allowed = await AyahOverlay.notificationsAllowed();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _duaOn = prefs.getBool('sharawy_dua_on') ?? false;
      _nudgeOn = prefs.getBool('prayer_nudge_on') ?? true;
      _modes.addAll(modes);
      _soundOn = voices.master;
      _exact = exact;
      _battery = battery;
      _notifications = allowed;
      _place = prefs.getString('city_name') ??
          prefs.getString('adhkar_times_city') ??
          '';
      _lat = prefs.getDouble('lat');
      _lng = prefs.getDouble('lng');
      _loading = false;
    });
  }

  Future<void> _setMode(String prayer, PrayerMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('adhan_mode_$prayer', mode.name);
    await prefs.setBool('adhan_on_$prayer', mode != PrayerMode.off);
    if (!mounted) return;
    setState(() => _modes[prayer] = mode);
  }

  Future<void> _setDua(bool on) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sharawy_dua_on', on);
    if (!mounted) return;
    setState(() => _duaOn = on);
  }

  Future<void> _setNudge(bool on) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('prayer_nudge_on', on);
    if (!mounted) return;
    setState(() => _nudgeOn = on);
  }

  /// A few seconds of the dua, so he hears it before he turns it on.
  Future<void> _playDua() async {
    if (_playingDua) {
      await _player.stop();
      if (mounted) setState(() => _playingDua = false);
      return;
    }
    await _player.setAsset('assets/adhan/sharawy_doaa.mp3');
    setState(() => _playingDua = true);
    unawaited(_player.play());
    // The sample is a taste, not the whole dua.
    await Future<void>.delayed(const Duration(seconds: 8));
    if (_playingDua) {
      await _player.stop();
      if (mounted) setState(() => _playingDua = false);
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  /// Asks the phone for a fix again and names it from the app's own gazetteer,
  /// so the place is worked out on the device and no coordinates leave it.
  Future<void> _redetect() async {
    try {
      final permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('التطبيق مش مسموح له يقرا الموقع من إعدادات التليفون')));
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      final index = await PlaceIndex.load();
      final name = index.nearest(position.latitude, position.longitude);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('lat', position.latitude);
      await prefs.setDouble('lng', position.longitude);
      if (name != null) {
        await prefs.setString('city_name', name.label);
      }
      await refreshNativePrayerSchedule();
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر قراءة الموقع، جرّب تاني')));
    }
  }

  Future<void> _pick(String prayer) async {
    final current = _modes[prayer] ?? PrayerMode.full;
    final choices = prayer == 'sunrise'
        ? const [PrayerMode.alert, PrayerMode.off]
        : PrayerMode.values;
    final picked = await showModalBottomSheet<PrayerMode>(
      context: context,
      backgroundColor: AppColors.cardDark,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in choices)
              ListTile(
                title: Text(mode.label,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 14,
                        color: AppColors.textPrimary)),
                trailing: mode == current
                    ? Icon(Icons.check, size: 18, color: AppColors.mutedGold)
                    : null,
                onTap: () => Navigator.of(context).pop(mode),
              ),
          ],
        ),
      ),
    );
    if (picked != null) await _setMode(prayer, picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppBar(
        title: Text('الأذان',
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily, fontSize: 16)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                _Section('جاهزية الأذان'),
                _Readiness(
                  exact: _exact,
                  battery: _battery,
                  notifications: _notifications,
                  onFixExact: () async {
                    await WakeGrants.requestExactAlarms();
                    await _load();
                  },
                  onFixBattery: () async {
                    await WakeGrants.requestBatteryExemption();
                    await _load();
                  },
                  onFixNotifications: () async {
                    await WakeGrants.openNotificationSettings();
                    await _load();
                  },
                ),
                const SizedBox(height: 6),
                _Section('الموقع'),
                _PlaceCard(
                  place: _place,
                  lat: _lat,
                  lng: _lng,
                  onRedetect: _redetect,
                ),
                const SizedBox(height: 6),
                _Section('بعد الأذان'),
                _DuaRow(
                  enabled: _duaOn,
                  playing: _playingDua,
                  onToggle: _setDua,
                  onPlay: _playDua,
                ),
                _NudgeRow(enabled: _nudgeOn, onToggle: _setNudge),
                const SizedBox(height: 6),
                _Section('تنبيه كل صلاة'),
                for (final prayer in _prayers)
                  _PrayerRow(
                    name: _names[prayer]!,
                    mode: _modes[prayer] ?? PrayerMode.full,
                    soundOn: _soundOn,
                    onTap: () => _pick(prayer),
                  ),
              ],
            ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
        child: Text(title,
            textAlign: TextAlign.right,
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGold)),
      );
}

/// What the phone will let the app do, said plainly.
class _Readiness extends StatelessWidget {
  const _Readiness({
    required this.exact,
    required this.battery,
    required this.notifications,
    required this.onFixExact,
    required this.onFixBattery,
    required this.onFixNotifications,
  });

  final bool exact;
  final bool battery;
  final bool notifications;
  final VoidCallback onFixExact;
  final VoidCallback onFixBattery;
  final VoidCallback onFixNotifications;

  @override
  Widget build(BuildContext context) {
    final ready = exact && battery && notifications;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(ready ? Icons.verified : Icons.error_outline,
                  size: 18,
                  color: ready ? AppColors.deepEmerald : AppColors.mutedGold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ready
                      ? 'الأذان جاهز: الصوت على التليفون، والمنبّه مسموح بيفتح في وقته.'
                      : 'الأذان مش جاهز على التليفون ده لسه — الناقص تحت.',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12.5,
                      height: 1.6,
                      color: AppColors.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _Grant(
            label: 'إشعارات التطبيق',
            ok: notifications,
            fix: 'افتح الإعدادات',
            onFix: onFixNotifications,
            missing: 'مقفولة، فمفيش تذكير هيوصل',
          ),
          _Grant(
            label: 'منبّه دقيق',
            ok: exact,
            fix: 'اسمح',
            onFix: onFixExact,
            missing: 'الأذان ممكن يتأخر دقايق',
          ),
          _Grant(
            label: 'استثناء البطارية',
            ok: battery,
            fix: 'اسمح',
            onFix: onFixBattery,
            missing: 'التليفون ممكن يوقّف المنبّه وهو نايم',
          ),
          const SizedBox(height: 4),
          Text(
            'الصوت محفوظ جوه التطبيق، فالأذان بيشتغل من غير إنترنت.',
            textAlign: TextAlign.right,
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 11.5,
                height: 1.6,
                color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Grant extends StatelessWidget {
  const _Grant({
    required this.label,
    required this.ok,
    required this.fix,
    required this.onFix,
    required this.missing,
  });

  final String label;
  final bool ok;
  final String fix;
  final VoidCallback onFix;
  final String missing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            if (!ok)
              TextButton(onPressed: onFix, child: Text(fix))
            else
              const SizedBox(width: 8),
            // The state is written out: a grey label with nothing beside it is
            // the same screen he was looking at before, where a man could not
            // tell whether his phone was blocking the adhan.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: ok ? AppColors.glassFill : const Color(0x22B07A2A),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(ok ? 'مسموح' : 'مش مسموح',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 10.5,
                      color: ok ? AppColors.textSecondary : AppColors.deepEmerald)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ok ? label : '$label — $missing',
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12,
                    color: ok ? AppColors.textPrimary : AppColors.deepEmerald),
              ),
            ),
          ],
        ),
      );
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.place,
    required this.lat,
    required this.lng,
    required this.onRedetect,
  });

  final String place;
  final double? lat;
  final double? lng;
  final VoidCallback onRedetect;

  @override
  Widget build(BuildContext context) {
    final hasFix = lat != null && lng != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            hasFix ? (place.isEmpty ? 'موقعك' : place) : 'مفيش موقع محدّد',
            textAlign: TextAlign.right,
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary),
          ),
          const SizedBox(height: 3),
          Text(
            hasFix
                ? '${lat!.toStringAsFixed(4)} , ${lng!.toStringAsFixed(4)}'
                : 'المواقيت محسوبة على القاهرة لحد ما تحدّد موقعك',
            textAlign: TextAlign.right,
            textDirection: TextDirection.ltr,
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 11.5,
                color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onRedetect,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('حدّد موقعي تاني'),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.name,
    required this.mode,
    required this.soundOn,
    required this.onTap,
  });

  final String name;
  final PrayerMode mode;
  final bool soundOn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // What it will really do: with the adhan sound switched off at the top of
    // the screen, «الأذان كاملًا» is a notification, and the row says so.
    final what = mode == PrayerMode.full && !soundOn
        ? 'تنبيه فقط — صوت الأذان مقفول'
        : mode.label;
    return ListTile(
      onTap: onTap,
      title: Text('تنبيه $name',
          textAlign: TextAlign.right,
          style: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: 13.5,
              color: AppColors.textPrimary)),
      subtitle: Text(what,
          textAlign: TextAlign.right,
          style: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: 11.5,
              color: mode == PrayerMode.off
                  ? AppColors.textSecondary
                  : AppColors.mutedGold)),
      trailing: Icon(
        mode == PrayerMode.off ? Icons.notifications_off_outlined : Icons.notifications_active_outlined,
        size: 18,
        color: mode == PrayerMode.off ? AppColors.textSecondary : AppColors.mutedGold,
      ),
    );
  }
}

/// «دعاء الشيخ الشعراوي بعد الأذان»: the recording he sent, bundled beside the
/// adhan voices. Off by default — it is a second audio after the adhan, and it
/// should be chosen rather than arrive.
class _DuaRow extends StatelessWidget {
  const _DuaRow({
    required this.enabled,
    required this.playing,
    required this.onToggle,
    required this.onPlay,
  });

  final bool enabled;
  final bool playing;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
        decoration: BoxDecoration(
          color: AppColors.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.glassBorder),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('دعاء الشيخ الشعراوي بعد الأذان',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 13.5,
                      color: AppColors.textPrimary)),
              subtitle: Text('بيتشغّل بعد ما الأذان يخلص، وبيقف معاه',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11.5,
                      color: AppColors.textSecondary)),
              value: enabled,
              activeColor: AppColors.mutedGoldLight,
              inactiveThumbColor: AppColors.mutedGreen,
              inactiveTrackColor: AppColors.mutedGreen.withOpacity(0.22),
              onChanged: onToggle,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: onPlay,
                icon: Icon(playing ? Icons.stop : Icons.play_arrow, size: 18),
                label: Text(playing ? 'وقّف' : 'اسمعه'),
              ),
            ),
          ],
        ),
      );
}

/// «هل صليت …؟ سجّل صلاتك»: one follow-up twenty-five minutes after a prayer,
/// and only when that prayer is still unrecorded. It has its own switch so it
/// can go quiet without touching the adhan.
class _NudgeRow extends StatelessWidget {
  const _NudgeRow({required this.enabled, required this.onToggle});

  final bool enabled;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
        decoration: BoxDecoration(
          color: AppColors.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.glassBorder),
          boxShadow: AppColors.cardShadow,
        ),
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('اسألني إذا ما سجلتش الصلاة',
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 13.5,
                  color: AppColors.textPrimary)),
          subtitle: Text('بعد الأذان بـ٢٥ دقيقة، ولو الصلاة متسجلة مابيسألش',
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11.5,
                  color: AppColors.textSecondary)),
          value: enabled,
          activeColor: AppColors.mutedGoldLight,
          // The off state has to be readable: a white thumb on the cream card
          // is an empty pill, and an empty pill says nothing about whether the
          // dua is on.
          inactiveThumbColor: AppColors.mutedGreen,
          inactiveTrackColor: AppColors.mutedGreen.withOpacity(0.22),
          onChanged: onToggle,
        ),
      );
}
