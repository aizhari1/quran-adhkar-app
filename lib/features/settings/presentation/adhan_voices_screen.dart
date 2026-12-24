import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/theme/app_colors.dart';
import '../data/adhan_voices.dart';

/// «صوت الأذان»: which recording plays, a separate one for Fajr, which prayers
/// it plays for, and the one Android grant that decides whether it starts on
/// the minute.
class AdhanVoicesScreen extends StatefulWidget {
  const AdhanVoicesScreen({super.key});

  @override
  State<AdhanVoicesScreen> createState() => _AdhanVoicesScreenState();
}

class _AdhanVoicesScreenState extends State<AdhanVoicesScreen> {
  static const _channel = MethodChannel('athkar/overlay');

  final AudioPlayer _player = AudioPlayer();
  String _voice = adhanVoices.first.id;
  String _fajr = fajrVoices.first.id;
  bool _master = false;
  bool _screen = false;
  final Map<String, bool> _prayers = {
    for (final p in adhanPrayers) p[0]: true,
  };
  String? _playing;
  bool? _exactAlarms;

  @override
  void initState() {
    super.initState();
    _load();
    _checkExactAlarms();
  }

  Future<void> _load() async {
    final prefs = await AdhanPrefs.read();
    final screen =
        (await SharedPreferences.getInstance()).getBool('adhan_screen_on') ??
            false;
    final prayers = <String, bool>{};
    for (final p in adhanPrayers) {
      prayers[p[0]] = await AdhanPrefs.prayerOn(p[0]);
    }
    if (!mounted) return;
    setState(() {
      _voice = prefs.voice;
      _fajr = prefs.fajr;
      _master = prefs.master;
      _screen = screen;
      _prayers
        ..clear()
        ..addAll(prayers);
    });
  }

  Future<void> _checkExactAlarms() async {
    try {
      final ok = await _channel.invokeMethod<bool>('canExactAlarms');
      if (mounted) setState(() => _exactAlarms = ok ?? true);
    } on PlatformException {
      if (mounted) setState(() => _exactAlarms = true);
    } on MissingPluginException {
      if (mounted) setState(() => _exactAlarms = true);
    }
  }

  Future<void> _preview(String url, String id) async {
    try {
      if (_playing == id) {
        await _player.stop();
        setState(() => _playing = null);
        return;
      }
      setState(() => _playing = id);
      if (url.startsWith('asset:')) {
        await _player.setAsset(url.substring(6));
      } else {
        await _player.setUrl(url);
      }
      await _player.play();
      if (mounted) setState(() => _playing = null);
    } catch (_) {
      if (!mounted) return;
      setState(() => _playing = null);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مش قادر أشغّل الصوت على الجهاز ده')));
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('صوت الأذان')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _card(children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('تشغيل صوت الأذان'),
              subtitle: const Text(
                  'الصوت محفوظ داخل التطبيق، بيتشغّل من غير نت. وفي الوضع الصامت بيسكت.'),
              value: _master,
              activeColor: AppColors.mutedGoldLight,
              onChanged: (v) async {
                setState(() => _master = v);
                await AdhanPrefs.setMaster(v);
                await _pushToService();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('شاشة الأذان وقت الصلاة'),
              subtitle: const Text(
                  'لو الأذان شغّال، تقدر توقفه من الشاشة أو من الإشعار.'),
              value: _screen,
              activeColor: AppColors.mutedGoldLight,
              onChanged: (enabled) async {
                await (await SharedPreferences.getInstance())
                    .setBool('adhan_screen_on', enabled);
                if (mounted) setState(() => _screen = enabled);
              },
            ),
            if (_screen)
              Wrap(children: [
                TextButton(
                  onPressed: () async {
                    try {
                      await _channel.invokeMethod<void>('requestOverlay');
                    } on MissingPluginException {/* Android only. */}
                  },
                  child: const Text('السماح بالظهور فوق التطبيقات'),
                ),
                TextButton(
                  onPressed: () async {
                    try {
                      await _channel.invokeMethod<void>('allowFullScreenAdhan');
                    } on MissingPluginException {/* Android only. */}
                  },
                  child: const Text('السماح بالظهور على شاشة القفل'),
                ),
              ]),
            if (_master)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      icon: Icon(
                          _playing == 'adhan'
                              ? Icons.stop_circle_outlined
                              : Icons.play_circle_outline,
                          size: 18),
                      label: const Text('جرّب الأذان دلوقتي'),
                      onPressed: () async {
                        if (_playing == 'adhan') {
                          await _channel.invokeMethod('stopAdhan');
                          setState(() => _playing = null);
                          return;
                        }
                        final url = adhanUrlFor('dhuhr', _voice, _fajr);
                        final why = await _channel.invokeMethod<String>(
                                'testAdhan',
                                {'url': url, 'label': 'تجربة'}) ??
                            '';
                        if (!mounted) return;
                        setState(() => _playing =
                            why == 'started' ? 'adhan' : null);
                        if (why == 'silent') {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'التليفون على الصامت — الأذان مش بيشتغل في الصامت')));
                        } else if (why == 'no-url') {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('اختار صوت الأول')));
                        }
                      },
                    ),
                    const SizedBox(width: 10),
                    if (_playing == 'adhan')
                      Text('بيشتغل…',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                  ],
                ),
              ),
            if (_master)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      icon: Icon(
                          _playing == 'adhan'
                              ? Icons.stop_circle_outlined
                              : Icons.play_circle_outline,
                          size: 18),
                      label: const Text('جرّب الأذان دلوقتي'),
                      onPressed: () async {
                        if (_playing == 'adhan') {
                          await _channel.invokeMethod('stopAdhan');
                          setState(() => _playing = null);
                          return;
                        }
                        final url = adhanUrlFor('dhuhr', _voice, _fajr);
                        final why = await _channel.invokeMethod<String>(
                                'testAdhan', {'url': url, 'label': 'تجربة'}) ??
                            '';
                        if (!mounted) return;
                        setState(
                            () => _playing = why == 'started' ? 'adhan' : null);
                        if (why == 'silent') {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                              content: Text(
                                  'التليفون على الصامت — الأذان مش بيشتغل في الصامت')));
                        } else if (why == 'no-url') {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('اختار صوت الأول')));
                        }
                      },
                    ),
                    const SizedBox(width: 10),
                    if (_playing == 'adhan')
                      Text('بيشتغل…',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                  ],
                ),
              ),
          ]),
          const SizedBox(height: 18),
          _label('الصوت'),
          _card(children: [
            for (final v in adhanVoices)
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: v.id,
                groupValue: _voice,
                activeColor: AppColors.deepEmerald,
                title: Text(v.name),
                subtitle: v.note.isEmpty ? null : Text(v.note),
                secondary: IconButton(
                  tooltip: 'اسمع',
                  icon: Icon(
                      _playing == v.id
                          ? Icons.stop_circle_outlined
                          : Icons.play_circle_outline,
                      color: AppColors.mutedGold),
                  onPressed: () => _preview(v.url, v.id),
                ),
                onChanged: (id) async {
                  if (id == null) return;
                  setState(() => _voice = id);
                  await AdhanPrefs.setVoice(id);
                  await _pushToService();
                },
              ),
          ]),
          const SizedBox(height: 18),
          _label('الفجر'),
          _card(children: [
            for (final v in fajrVoices)
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: v.id,
                groupValue: _fajr,
                activeColor: AppColors.deepEmerald,
                title: Text(v.name),
                subtitle: v.note.isEmpty ? null : Text(v.note),
                secondary: v.url.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'اسمع',
                        icon: Icon(
                            _playing == v.id
                                ? Icons.stop_circle_outlined
                                : Icons.play_circle_outline,
                            color: AppColors.mutedGold),
                        onPressed: () => _preview(v.url, v.id),
                      ),
                onChanged: (id) async {
                  if (id == null) return;
                  setState(() => _fajr = id);
                  await AdhanPrefs.setFajr(id);
                  await _pushToService();
                },
              ),
          ]),
          const SizedBox(height: 18),
          _label('لكل صلاة'),
          _card(children: [
            for (final p in adhanPrayers)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(p[1]),
                value: _prayers[p[0]] ?? true,
                activeColor: AppColors.mutedGoldLight,
                onChanged: (v) async {
                  setState(() => _prayers[p[0]] = v);
                  await AdhanPrefs.setPrayer(p[0], v);
                  await _pushToService();
                },
              ),
          ]),
          const SizedBox(height: 18),
          _label('التوقيت'),
          _card(children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                  _exactAlarms == false
                      ? Icons.alarm_off_outlined
                      : Icons.alarm_on_outlined,
                  color: _exactAlarms == false
                      ? AppColors.warning
                      : AppColors.deepEmerald),
              title: Text(_exactAlarms == false
                  ? 'الأذان مش مظبوط على الدقيقة'
                  : 'الأذان مظبوط على الدقيقة'),
              subtitle: Text(_exactAlarms == false
                  ? 'من غير إذن «المنبهات والتذكيرات» الأذان ممكن يبدأ متأخر دقايق، وأكتر لو التليفون سايب من غير استخدام.'
                  : 'التطبيق عنده إذن المنبهات والتذكيرات، فالأذان يبدأ في وقته.'),
              trailing: _exactAlarms == false
                  ? TextButton(
                      onPressed: () async {
                        await _channel.invokeMethod('requestExactAlarms');
                        await Future<void>.delayed(const Duration(seconds: 1));
                        await _checkExactAlarms();
                      },
                      child: const Text('اسمح'))
                  : null,
            ),
          ]),
          const SizedBox(height: 14),
          Text(
            'كل الأصوات محفوظة داخل التطبيق وتشتغل بدون نت. الأسماء كما تُعرف بها التسجيلات.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  /// The service owns the alarms, so every change goes straight to it.
  Future<void> _pushToService() async {
    try {
      await _channel.invokeMethod('refreshAdhan', {
        'on': _master,
        'voice': adhanUrlFor('dhuhr', _voice, _fajr),
        'fajrVoice': adhanUrlFor('fajr', _voice, _fajr),
        'prayers': {
          for (final p in adhanPrayers) p[0]: _prayers[p[0]] ?? true,
        },
      });
    } on PlatformException {
      // Nothing to do on a platform without the service.
    } on MissingPluginException {
      // Same.
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        child: Text(text,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary)),
      );

  Widget _card({required List<Widget> children}) => Container(
        decoration: BoxDecoration(
            color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.glassBorder)),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(children: children),
      );
}
