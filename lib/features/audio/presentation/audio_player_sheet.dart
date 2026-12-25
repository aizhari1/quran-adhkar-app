import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../quran/data/quran_pages.dart';
import '../../quran/data/surah_metadata.dart';
import '../data/audio_library.dart';

Future<void> showAudioPlayerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cardDark,
    showDragHandle: true,
    builder: (_) => const AudioPlayerSheet(),
  );
}

/// The player, over whatever the reader was looking at.
///
/// The panel above the controls shows the surah's opening — «مطلع السورة» —
/// and says so. It is not a highlighted ayah: these recordings are one file a
/// surah with no timing data, so an ayah band here would move on its own
/// schedule and lie about where the reciter is.
class AudioPlayerSheet extends ConsumerStatefulWidget {
  const AudioPlayerSheet({super.key});

  @override
  ConsumerState<AudioPlayerSheet> createState() => _AudioPlayerSheetState();
}

class _AudioPlayerSheetState extends ConsumerState<AudioPlayerSheet> {
  double? _progress;

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(audioPlaybackProvider);
    final playback = ref.read(audioPlaybackProvider.notifier);
    if (now == null) {
      return const SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('مفيش حاجة شغّالة'),
        ),
      );
    }
    final player = playback.player;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 2, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('سورة ${now.surahName}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 3),
            Text('${now.reciter.name} · ${now.edition.style}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12.5,
                    color: AppColors.mutedGold)),
            const SizedBox(height: 4),
            if (now.notice != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(now.notice!,
                    style: const TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12,
                        color: Color(0xFFB4553F))),
              ),
            Text(now.offline ? 'بتتقرأ من التليفون' : 'بتتقرأ من النت',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 10.5,
                    color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            _OpeningPanel(surah: now.surah),
            const SizedBox(height: 12),
            StreamBuilder<Duration>(
              stream: player.positionStream,
              builder: (context, position) {
                final total = player.duration;
                final at = position.data ?? Duration.zero;
                final value = (total != null && total.inMilliseconds > 0)
                    ? (at.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0)
                    : (_progress ?? 0.0);
                return Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 4,
                        backgroundColor: AppColors.glassBorder,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.mutedGold),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_clock(at),
                            style: TextStyle(
                                fontFamily:
                                    AppTypography.arabicUiFontFamily,
                                fontSize: 10.5,
                                color: AppColors.textSecondary)),
                        Text(total == null ? '—' : _clock(total),
                            style: TextStyle(
                                fontFamily:
                                    AppTypography.arabicUiFontFamily,
                                fontSize: 10.5,
                                color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'اللي قبلها',
                  onPressed: now.previous == null
                      ? null
                      : () => playback.step(now.previous!),
                  icon: AppIconView(AppIcon.back,
                      size: 22,
                      color: now.previous == null
                          ? AppColors.textSecondary.withOpacity(0.4)
                          : AppColors.textPrimary),
                ),
                const SizedBox(width: 14),
                IconButton(
                  tooltip: now.playing ? 'وقف' : 'كمّل',
                  onPressed: playback.toggle,
                  icon: AppIconView(
                      now.playing ? AppIcon.pause : AppIcon.play,
                      size: 34,
                      filled: true,
                      color: AppColors.mutedGold),
                ),
                const SizedBox(width: 14),
                IconButton(
                  tooltip: 'اللي بعدها',
                  onPressed:
                      now.next == null ? null : () => playback.step(now.next!),
                  icon: AppIconView(AppIcon.next,
                      size: 22,
                      color: now.next == null
                          ? AppColors.textSecondary.withOpacity(0.4)
                          : AppColors.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _SaveButton(now: now),
          ],
        ),
      ),
    );
  }

  String _clock(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${arabicDigits(minutes)}:$seconds';
  }
}

/// The surah's first verse, in the mushaf face, under the words that say what
/// it is. The ayah's own medallion carries its number.
class _OpeningPanel extends ConsumerWidget {
  const _OpeningPanel({required this.surah});

  final int surah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = ref.watch(mushafProvider).valueOrNull;
    String? text;
    int? ayah;
    if (pages != null) {
      for (final page in pages) {
        for (final row in (page as List<dynamic>)) {
          final line = row as List<dynamic>;
          if ((line[0] as num).toInt() == surah) {
            text = line[2] as String;
            ayah = (line[1] as num).toInt();
            break;
          }
        }
        if (text != null) break;
      }
    }
    final name = allSurahs
        .firstWhere((m) => m.number == surah,
            orElse: () => allSurahs.first)
        .nameArabic;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.glassBorder),
        color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('مطلع سورة $name',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 10.5,
                      color: AppColors.mutedGold)),
              const Spacer(),
              if (ayah != null)
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.mutedGold.withOpacity(0.7)),
                  ),
                  child: Text(arabicDigits(ayah),
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 9.5,
                          color: AppColors.mutedGold)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text ?? '…',
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontFamily: AppTypography.quranFontFamily,
                fontSize: 19,
                height: 1.9,
                color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends ConsumerStatefulWidget {
  const _SaveButton({required this.now});

  final AudioNow now;

  @override
  ConsumerState<_SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends ConsumerState<_SaveButton> {
  bool _busy = false;
  double _progress = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.now.offline) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIconView(AppIcon.check, size: 15, color: AppColors.mutedGreen),
          const SizedBox(width: 6),
          Text('محفوظة على التليفون',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11.5,
                  color: AppColors.mutedGreen)),
        ],
      );
    }
    return OutlinedButton.icon(
      onPressed: _busy ? null : _download,
      icon: _busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2))
          : const AppIconView(AppIcon.download, size: 16),
      label: Text(_busy
          ? 'بتتحمّل… ${arabicDigits((_progress * 100).round())}٪'
          : 'حمّل السورة للاستماع من غير نت'),
    );
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _progress = 0;
    });
    try {
      final store = await ref.read(audioStoreProvider.future);
      await store.download(
        reciter: widget.now.reciter,
        edition: widget.now.edition,
        surah: widget.now.surah,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() => _progress = total <= 0 ? 0 : received / total);
        },
      );
      ref.invalidate(audioStoreProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('اتحمّلت. هتشتغل من غير نت من دلوقتي.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('التحميل ما كمّلش. جرّب تاني.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
