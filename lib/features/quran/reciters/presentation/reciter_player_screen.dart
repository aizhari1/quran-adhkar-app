import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/format/arabic_numbers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/surah_metadata.dart';
import '../../../../core/widgets/back_text_button.dart';
import '../data/surah_reciters.dart';

/// One surah of one recitation: play, pause, and move along the surah.
///
/// The file is streamed from MP3Quran and never kept: what the app holds is the
/// position in it. Seeking works because a surah is a file, not a live feed.
class ReciterPlayerScreen extends StatefulWidget {
  const ReciterPlayerScreen({
    super.key,
    required this.reciterId,
    required this.surah,
  });

  final String reciterId;
  final int surah;

  @override
  State<ReciterPlayerScreen> createState() => _ReciterPlayerScreenState();
}

class _ReciterPlayerScreenState extends State<ReciterPlayerScreen> {
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subs = [];
  bool _loading = true;
  String? _error;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _dragging = false;

  SurahReciter? get _reciter => surahReciterById(widget.reciterId);

  @override
  void initState() {
    super.initState();
    _subs.add(_player.playerStateStream.listen((s) {
      if (mounted) setState(() {});
    }));
    _subs.add(_player.positionStream.listen((p) {
      if (mounted && !_dragging) setState(() => _position = p);
    }));
    _subs.add(_player.durationStream.listen((d) {
      if (mounted && d != null) setState(() => _duration = d);
    }));
    _load();
  }

  Future<void> _load() async {
    final reciter = _reciter;
    if (reciter == null) {
      setState(() {
        _loading = false;
        _error = 'لا يوجد هذا القارئ';
      });
      return;
    }
    try {
      await _player.setUrl(reciter.surah(widget.surah).toString());
      if (mounted) setState(() => _loading = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نفتح السورة دلوقتي. اتأكد من النت وجرّب تاني.';
        });
      }
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
    if (mounted) setState(() {});
  }

  String _clock(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = d.inHours;
    return arabicDigits(h > 0 ? '$h:$m:$s' : '$m:$s');
  }

  @override
  Widget build(BuildContext context) {
    final reciter = _reciter;
    final surah = surahByNumber(widget.surah);
    final total = _duration.inMilliseconds;
    final value = total == 0
        ? 0.0
        : _position.inMilliseconds.clamp(0, total).toDouble() / total;
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 96,
        leading: const BackTextButton(),
        title: Text(reciter?.name ?? 'القراء'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
          child: Column(
            children: [
              Text(
                surah.nameArabic,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                '${arabicDigits(surah.ayahCount)} آية · ${reciter?.style ?? ''}',
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12.5,
                    color: AppColors.textSecondary),
              ),
              const SizedBox(height: 28),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 13,
                        color: AppColors.mutedGold),
                  ),
                ),
              const Spacer(),
              GestureDetector(
                onTap: _loading ? null : _toggle,
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.deepEmerald,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.deepEmerald.withOpacity(.28),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: _loading
                      ? Padding(
                          padding: const EdgeInsets.all(30),
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.cream)),
                        )
                      : Icon(
                          _player.playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 48,
                          color: AppColors.cream,
                        ),
                ),
              ),
              const SizedBox(height: 22),
              Slider(
                value: value.toDouble(),
                onChanged: total == 0
                    ? null
                    : (v) {
                        setState(() {
                          _dragging = true;
                          _position = Duration(
                              milliseconds: (v * total).round());
                        });
                      },
                onChangeEnd: total == 0
                    ? null
                    : (v) async {
                        _dragging = false;
                        await _player.seek(
                            Duration(milliseconds: (v * total).round()));
                      },
                activeColor: AppColors.mutedGold,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Text(
                      _clock(_position),
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 12,
                          color: AppColors.textSecondary),
                    ),
                    const Spacer(),
                    Text(
                      _clock(_duration),
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 12,
                          color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                'التلاوة من مكتبة MP3Quran، تُسمع من غير تحميل.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11.5,
                    color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
