import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';

/// إذاعة القرآن الكريم من القاهرة, live.
///
/// The address is the station's own HLS, the one its website loads. Its older
/// MP3 endpoint answers over https with a redirect to plain http, which Android
/// refuses on a modern target, so the player never opened it.
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  static const String streamUrl =
      'https://service.webvideocore.net/CL1olYogIrDWvwqiIKK7eCxOS4PStqG9DuEjAr2ZjZQtvS3d4y9r0cvRhvS17SGN/a_7a4vuubc6mo8.m3u8';
  static const String officialSite = 'https://misrquran.gov.eg/';

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  final AudioPlayer _player = AudioPlayer();
  Timer? _tick;
  Duration _listening = Duration.zero;
  bool _starting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_player.playing) {
      await _player.stop();
      _tick?.cancel();
      if (mounted) {
        setState(() {
          _listening = Duration.zero;
        });
      }
      return;
    }
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      await _player.setUrl(RadioScreen.streamUrl);
      await _player.play();
      _tick?.cancel();
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _listening += const Duration(seconds: 1));
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'مش قادرين نوصّل للإذاعة دلوقتي. اتأكد من النت وجرّب تاني.');
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final buffering = _starting ||
        (_player.processingState == ProcessingState.loading ||
            _player.processingState == ProcessingState.buffering);
    return Scaffold(
      appBar: AppBar(title: const Text('إذاعة القرآن الكريم')),
      body: SafeArea(
        child: RadioView(
          playing: _player.playing,
          buffering: buffering,
          listening: _listening,
          error: _error,
          onToggle: _toggle,
          onOpenSite: () async {
            try {
              await launchUrl(Uri.parse(RadioScreen.officialSite),
                  mode: LaunchMode.externalApplication);
            } catch (_) {/* Nothing to add: the button simply does nothing. */}
          },
        ),
      ),
    );
  }
}

/// The station card, apart from the player so its states can be looked at
/// without a platform underneath: playing, waiting, and the failure it shows
/// when the stream cannot be opened.
class RadioView extends StatelessWidget {
  const RadioView({
    super.key,
    required this.playing,
    required this.buffering,
    required this.listening,
    required this.error,
    required this.onToggle,
    required this.onOpenSite,
  });

  final bool playing;
  final bool buffering;
  final Duration listening;
  final String? error;
  final VoidCallback onToggle;
  final VoidCallback onOpenSite;

  static String _clock(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = d.inHours;
    return arabicDigits(h > 0 ? '$h:$m:$s' : '$m:$s');
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              decoration: BoxDecoration(
                color: AppColors.cardDark,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Column(
                children: [
                  AppIconView(AppIcon.mic, size: 34, color: AppColors.mutedGold),
                  const SizedBox(height: 14),
                  Text(
                    'إذاعة القرآن الكريم من القاهرة',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'بث مباشر',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 13,
                        color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 22),
                  GestureDetector(
                    onTap: buffering ? null : onToggle,
                    child: Container(
                      width: 84,
                      height: 84,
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
                      child: buffering
                          ? Padding(
                              padding: const EdgeInsets.all(26),
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.cream)),
                            )
                          : Icon(
                              playing
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              size: 44,
                              color: AppColors.cream,
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    buffering
                        ? 'بنوصّل بالبث…'
                        : playing
                            ? 'شغّال دلوقتي — دوس عشان توقف'
                            : 'دوس عشان تسمع البث',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 13,
                        color: AppColors.textSecondary),
                  ),
                  if (playing && !buffering) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                              color: Color(0xFFC0553F),
                              shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'على الهوا · ${_clock(listening)}',
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 12,
                              color: AppColors.mutedGold),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 14),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 13,
                    color: AppColors.mutedGold),
              ),
            ],
            const Spacer(),
            TextButton(
              onPressed: onOpenSite,
              child: Text(
                'الموقع الرسمي للإذاعة',
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily, fontSize: 13),
              ),
            ),
          ],
        ),
      );
}
