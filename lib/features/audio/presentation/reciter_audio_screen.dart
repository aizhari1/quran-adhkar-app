import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/back_text_button.dart';
import '../../quran/data/surah_metadata.dart';
import '../data/audio_library.dart';
import 'audio_library_screen.dart' show formatBytes;
import 'audio_player_sheet.dart';

/// One reader: their editions, and the 114 surahs they recite, each with the
/// button that saves it to the phone and the one that plays it.
class ReciterAudioScreen extends ConsumerStatefulWidget {
  const ReciterAudioScreen({super.key, required this.reciterId});

  final int reciterId;

  @override
  ConsumerState<ReciterAudioScreen> createState() => _ReciterAudioScreenState();
}

class _ReciterAudioScreenState extends ConsumerState<ReciterAudioScreen> {
  AudioEdition? _edition;
  final Map<int, double> _progress = {};
  final Set<int> _busy = {};

  Future<void> _download(AudioReciter reciter, AudioEdition edition, int surah) async {
    if (_busy.contains(surah)) return;
    setState(() {
      _busy.add(surah);
      _progress[surah] = 0;
    });
    final store = await ref.read(audioStoreProvider.future);
    try {
      await store.download(
        reciter: reciter,
        edition: edition,
        surah: surah,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _progress[surah] = total <= 0 ? 0 : received / total;
          });
        },
      );
      if (!mounted) return;
      ref.invalidate(audioStoreProvider);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('اتحمّلت سورة ${_surahName(surah)}')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('التحميل ما كمّلش. جرّب تاني والنت شغّال.')));
    } finally {
      if (mounted) {
        setState(() {
          _busy.remove(surah);
          _progress.remove(surah);
        });
      }
    }
  }

  Future<void> _delete(SavedSurah item) async {
    final store = await ref.read(audioStoreProvider.future);
    await store.delete(item);
    if (!mounted) return;
    ref.invalidate(audioStoreProvider);
    setState(() {});
  }

  String _surahName(int number) {
    for (final meta in allSurahs) {
      if (meta.number == number) return meta.nameArabic;
    }
    return 'سورة $number';
  }

  @override
  Widget build(BuildContext context) {
    final catalogue = ref.watch(audioCatalogueProvider);
    final store = ref.watch(audioStoreProvider).valueOrNull;
    final now = ref.watch(audioPlaybackProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        leading: const BackTextButton(),
        leadingWidth: 96,
        title: const Text('القارئ'),
        centerTitle: true,
      ),
      body: catalogue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('محتاج نت لعرض القراء')),
        data: (all) {
          AudioReciter? reciter;
          for (final r in all) {
            if (r.id == widget.reciterId) reciter = r;
          }
          if (reciter == null) {
            return const Center(child: Text('القارئ مش موجود'));
          }
          // Held in a final local: a captured nullable is not promoted inside
          // the item builders below.
          final reader = reciter;
          final edition = _edition ?? reader.primary;
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                sliver: SliverToBoxAdapter(
                  child: _Header(reciter: reader),
                ),
              ),
              if (reader.editions.length > 1)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  sliver: SliverToBoxAdapter(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final e in reader.editions)
                          _EditionChip(
                            label: e.style,
                            selected: e.id == edition.id,
                            onTap: () => setState(() => _edition = e),
                          ),
                      ],
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    '${arabicDigits(edition.surahs.length)} سورة · '
                    'التحميل بيخلّيها تشتغل من غير نت',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 11.5,
                        color: AppColors.textSecondary),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 30),
                sliver: SliverList.separated(
                  itemCount: edition.surahs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final surah = edition.surahs[i];
                    final saved = store?.find(reader.id, edition.id, surah);
                    final isNow = now != null &&
                        now.surah == surah &&
                        now.reciter.id == reader.id &&
                        now.edition.id == edition.id;
                    return _SurahRow(
                      surah: surah,
                      name: _surahName(surah),
                      savedBytes: saved?.bytes,
                      progress: _progress[surah],
                      busy: _busy.contains(surah),
                      playing: isNow && now.playing,
                      onPlay: () async {
                        await ref.read(audioPlaybackProvider.notifier).play(
                              reciter: reader,
                              edition: edition,
                              surah: surah,
                            );
                        if (!context.mounted) return;
                        await showAudioPlayerSheet(context);
                      },
                      onToggle: () =>
                          ref.read(audioPlaybackProvider.notifier).toggle(),
                      onDownload: () => _download(reader, edition, surah),
                      onDelete: saved == null ? null : () => _delete(saved),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.reciter});

  final AudioReciter reciter;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Container(
            width: 74,
            height: 74,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.cardDark,
              border: Border.all(
                  color: AppColors.mutedGold.withOpacity(0.7), width: 1.5),
            ),
            child: Text(
              reciter.name.characters.first,
              style: TextStyle(
                  fontFamily: AppTypography.classicArabic,
                  fontSize: 30,
                  color: AppColors.mutedGold),
            ),
          ),
          const SizedBox(height: 10),
          Text(reciter.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 3),
          Text(reciter.isEgyptianRadio ? 'من تسجيلات الإذاعة المصرية' : 'قارئ',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11.5,
                  color: AppColors.textSecondary)),
        ],
      );
}

class _EditionChip extends StatelessWidget {
  const _EditionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.mutedGold : AppColors.glassFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: selected ? AppColors.mutedGold : AppColors.glassBorder),
          ),
          child: Text(label,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.deepEmeraldDark
                      : AppColors.textSecondary)),
        ),
      );
}

class _SurahRow extends StatelessWidget {
  const _SurahRow({
    required this.surah,
    required this.name,
    required this.savedBytes,
    required this.progress,
    required this.busy,
    required this.playing,
    required this.onPlay,
    required this.onToggle,
    required this.onDownload,
    required this.onDelete,
  });

  final int surah;
  final String name;
  final int? savedBytes;
  final double? progress;
  final bool busy;
  final bool playing;
  final VoidCallback onPlay;
  final VoidCallback onToggle;
  final VoidCallback onDownload;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final saved = savedBytes != null;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: playing
                ? AppColors.mutedGold
                : AppColors.glassBorder),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Text(arabicDigits(surah),
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11,
                    color: AppColors.mutedGold)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(
                    saved
                        ? 'متحمّلة · ${formatBytes(savedBytes!)}'
                        : busy
                            ? 'بتتحمّل… ${arabicDigits(((progress ?? 0) * 100).round())}٪'
                            : 'من النت · تقدر تحمّلها',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 10.5,
                        color: saved
                            ? AppColors.mutedGold
                            : AppColors.textSecondary)),
              ],
            ),
          ),
          IconButton(
            tooltip: playing ? 'وقف' : 'اسمّع',
            onPressed: playing ? onToggle : onPlay,
            icon: AppIconView(playing ? AppIcon.pause : AppIcon.play,
                size: 24, color: AppColors.mutedGold),
          ),
          if (busy)
            const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2))
          else if (saved)
            IconButton(
              tooltip: 'امسحها من التليفون',
              onPressed: onDelete,
              icon: AppIconView(AppIcon.check,
                  size: 18, color: AppColors.mutedGreen),
            )
          else
            IconButton(
              tooltip: 'حمّلها',
              onPressed: onDownload,
              icon: AppIconView(AppIcon.download,
                  size: 18, color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}

/// Everything saved, with its size, so the phone's storage is never a surprise.
class SavedAudioScreen extends ConsumerWidget {
  const SavedAudioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(audioStoreProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        leading: const BackTextButton(),
        leadingWidth: 96,
        title: const Text('المتحمّل'),
        centerTitle: true,
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('تعذّر فتح الملفات')),
        data: (store) {
          final items = store.all;
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                    'مفيش حاجة متحمّلة لسه. افتح قارئ وحمّل سورة، وهتشتغل من غير نت.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 14,
                        height: 1.8,
                        color: AppColors.textSecondary)),
              ),
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                child: Row(
                  children: [
                    Text(
                        '${arabicDigits(items.length)} سورة · '
                        '${formatBytes(store.totalBytes)}',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12.5,
                            color: AppColors.mutedGold)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final item = items[i];
                    final name = allSurahs
                        .firstWhere((m) => m.number == item.surah,
                            orElse: () => allSurahs.first)
                        .nameArabic;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.cardDark,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('سورة $name',
                                    style: TextStyle(
                                        fontFamily:
                                            AppTypography.arabicUiFontFamily,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary)),
                                Text(
                                    '${item.reciterName} · ${formatBytes(item.bytes)}',
                                    style: TextStyle(
                                        fontFamily:
                                            AppTypography.arabicUiFontFamily,
                                        fontSize: 10.5,
                                        color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'امسح',
                            onPressed: () async {
                              await store.delete(item);
                              ref.invalidate(audioStoreProvider);
                            },
                            icon: AppIconView(AppIcon.trash,
                                size: 18, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
