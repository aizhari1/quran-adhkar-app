import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../quran/data/surah_metadata.dart';

class AyahCard extends StatefulWidget {
  const AyahCard({super.key});

  @override
  State<AyahCard> createState() => _AyahCardState();
}

class _AyahCardState extends State<AyahCard> with WidgetsBindingObserver {
  static const _channel = MethodChannel('ayah');
  bool _on = false;
  int _read = 0;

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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    if (!mounted) return;
    setState(() {
      _on = p.getBool('ayah_on') ?? false;
      _read = p.getInt('ayah_index') ?? 0;
    });
  }

  Future<void> _toggle(bool v) async {
    if (v) {
      final p = await SharedPreferences.getInstance();
      await p.setString(
          'ayah_surahs', allSurahs.map((s) => s.nameArabic).join(','));
    }
    final ok = await _channel.invokeMethod<bool>(v ? 'start' : 'stop') ?? false;
    final p = await SharedPreferences.getInstance();
    await p.setBool('ayah_on', ok);
    await _load();
    if (v && !ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('فعّل الظهور فوق التطبيقات ثم شغّل الزر مرة أخرى')));
    }
  }

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Column(children: [
          SwitchListTile(
            title: const Text('آية مع كل فتح للموبايل'),
            subtitle: Text('قرأت $_read من 6236 آية'),
            value: _on,
            onChanged: _toggle,
          ),
          LinearProgressIndicator(
              value: _read / 6236, color: AppColors.mutedGold),
          if (_read >= 6236)
            TextButton(
              onPressed: () async {
                final p = await SharedPreferences.getInstance();
                await p.setInt('ayah_index', 0);
                await _load();
              },
              child: const Text('ابدأ ختمة جديدة'),
            ),
        ]),
      );
}
