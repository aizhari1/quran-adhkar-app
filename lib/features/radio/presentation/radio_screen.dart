import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';

/// إذاعة القرآن الكريم من القاهرة, live.
///
/// The station's own feed, not a rehosted copy: the stream address below is the
/// one the station publishes and that independent station directories list for
/// it. It is HTTPS and MP3, so it plays without a cleartext exception.
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  static const String streamUrl = 'https://stream.radiojar.com/8s5u5tpdtwzuv';
  static const String officialSite = 'https://misrquran.gov.eg/';

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  final AudioPlayer _player = AudioPlayer();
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
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_player.playing) {
      await _player.stop();
      if (mounted) setState(() {});
      return;
    }
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      await _player.setUrl(RadioScreen.streamUrl);
      await _player.play();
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
    final playing = _player.playing;
    final buffering = _starting ||
        (_player.processingState == ProcessingState.loading ||
            _player.processingState == ProcessingState.buffering);

    return Scaffold(
      appBar: AppBar(title: const Text('إذاعة القرآن الكريم')),
      body: SafeArea(
        child: Padding(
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
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'بث مباشر',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 22),
                    _PlayButton(
                      playing: playing,
                      buffering: buffering,
                      onTap: _toggle,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      buffering
                          ? 'بنوصّل بالبث…'
                          : playing
                              ? 'شغّال دلوقتي — دوس عشان توقف'
                              : 'دوس عشان تسمع البث',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.mutedGold),
                ),
              ],
              const Spacer(),
              TextButton(
                onPressed: () async {
                  try {
                    await launchUrl(Uri.parse(RadioScreen.officialSite),
                        mode: LaunchMode.externalApplication);
                  } catch (_) {/* Nothing to add: the button simply does nothing. */}
                },
                child: const Text('الموقع الرسمي للإذاعة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.playing,
    required this.buffering,
    required this.onTap,
  });

  final bool playing;
  final bool buffering;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: buffering ? null : onTap,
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
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.cream)),
              )
            : Icon(
                playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                size: 44,
                color: AppColors.cream,
              ),
      ),
    );
  }
}
