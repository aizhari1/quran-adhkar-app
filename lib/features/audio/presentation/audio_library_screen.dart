import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/back_text_button.dart';
import '../data/audio_library.dart';

/// The audio library: the reciters, and the surahs already on the phone.
///
/// Nothing here is bundled with the app and nothing is copied from anyone's
/// pictures: a reciter is a card of type — his name in our display face, the
/// style he recites in, and a ring — and a surah becomes available offline only
/// when the reader taps its download.
class AudioLibraryScreen extends ConsumerStatefulWidget {
  const AudioLibraryScreen({super.key});

  @override
  ConsumerState<AudioLibraryScreen> createState() => _AudioLibraryScreenState();
}

enum _Shelf { radio, major, all }

class _AudioLibraryScreenState extends ConsumerState<AudioLibraryScreen> {
  final _search = TextEditingController();
  String _query = '';
  _Shelf _shelf = _Shelf.radio;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<AudioReciter> _shown(List<AudioReciter> all) {
    final q = _query.trim();
    var list = all;
    if (q.isNotEmpty) {
      list = [for (final r in list) if (r.name.contains(q)) r];
    }
    switch (_shelf) {
      case _Shelf.radio:
        return [for (final r in list) if (r.isRadio) r];
      case _Shelf.major:
        return [for (final r in list) if (!r.isRadio) r];
      case _Shelf.all:
        return list;
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalogue = ref.watch(audioCatalogueProvider);
    final store = ref.watch(audioStoreProvider).valueOrNull;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        leading: const BackTextButton(),
        leadingWidth: 96,
        title: const Text('المكتبة الصوتية'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'اللي متحمّل',
            icon: const Icon(Icons.download_done, size: 22),
            onPressed: () => context.push('/audio/saved'),
          ),
        ],
      ),
      body: catalogue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _Message(
          text: 'قائمة القراء محتاجة نت. جرّب تاني لما يكون فيه اتصال.',
          onRetry: () => ref.invalidate(audioCatalogueProvider),
        ),
        data: (all) {
          final shown = _shown(all);
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: _Hero(
                    voices: all.where((r) => r.isRadio).length,
                    editions:
                        all.fold<int>(0, (sum, r) => sum + r.editions.length),
                    onTap: () => setState(() => _shelf = _Shelf.radio),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                sliver: SliverToBoxAdapter(
                  // Scrolls sideways rather than overflowing: the three chips
                  // are wider than a phone at this type size.
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                    children: [
                      _Chip(
                        label: 'قراء الرعيل الأول',
                        selected: _shelf == _Shelf.radio,
                        onTap: () => setState(() => _shelf = _Shelf.radio),
                      ),
                      const SizedBox(width: 8),
                      _Chip(
                        label: 'كبار القراء',
                        selected: _shelf == _Shelf.major,
                        onTap: () => setState(() => _shelf = _Shelf.major),
                      ),
                      const SizedBox(width: 8),
                      _Chip(
                        label: 'الجميع',
                        selected: _shelf == _Shelf.all,
                        onTap: () => setState(() => _shelf = _Shelf.all),
                      ),
                    ],
                  ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.glassFill,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          child: TextField(
                            controller: _search,
                            onChanged: (v) => setState(() => _query = v),
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 13.5,
                                color: AppColors.textPrimary),
                            decoration: InputDecoration(
                              hintText: 'دوّر على قارئ',
                              hintStyle: TextStyle(
                                  fontFamily: AppTypography.arabicUiFontFamily,
                                  fontSize: 13,
                                  color: AppColors.textSecondary
                                      .withOpacity(0.8)),
                              prefixIcon: Icon(Icons.search,
                                  size: 19, color: AppColors.textSecondary),
                              border: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 13),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${arabicDigits(shown.length)} قارئ',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
                            color: AppColors.mutedGold),
                      ),
                    ],
                  ),
                ),
              ),
              if (store != null && store.all.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  sliver: SliverToBoxAdapter(
                    child: _SavedRow(
                      count: store.all.length,
                      bytes: store.totalBytes,
                      onTap: () => context.push('/audio/saved'),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
                sliver: SliverGrid(
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.78,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _ReciterCard(reciter: shown[i]),
                    childCount: shown.length,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.voices, required this.editions, required this.onTap});

  final int voices;
  final int editions;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.mutedGold.withOpacity(0.55)),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                AppColors.deepEmerald.withOpacity(0.92),
                AppColors.deepEmeraldDark,
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: AppColors.mutedGold.withOpacity(0.8)),
                ),
                child: Text(
                  arabicDigits(voices),
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mutedGold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('أرشيف الإذاعة',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textOnEmerald)),
                    const SizedBox(height: 3),
                    Text(
                        'تسجيلات الإذاعة المصرية، مرتل ومجوّد، '
                        'و${arabicDigits(editions)} نسخة متلاوة',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 11.5,
                            height: 1.5,
                            color: AppColors.textOnEmerald.withOpacity(0.85))),
                  ],
                ),
              ),
              Icon(Icons.chevron_left,
                  size: 20, color: AppColors.mutedGold.withOpacity(0.9)),
            ],
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.mutedGold : AppColors.glassFill,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected
                    ? AppColors.mutedGold
                    : AppColors.glassBorder),
          ),
          child: Text(label,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.deepEmeraldDark
                      : AppColors.textSecondary)),
        ),
      );
}

/// One reciter, as type: no photograph, because a face on a card is a likeness
/// we have no right to and a picture of a man is not what tells a reader who he
/// is listening to.
class _ReciterCard extends StatelessWidget {
  const _ReciterCard({required this.reciter});

  final AudioReciter reciter;

  @override
  Widget build(BuildContext context) {
    final ring = reciter.isRadio ? AppColors.mutedGold : AppColors.mutedGreen;
    return InkWell(
      onTap: () => context.push('/audio/${reciter.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.cardDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ring.withOpacity(0.65), width: 1.4),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: ring.withOpacity(0.8), width: 1.2),
                      ),
                      child: Icon(Icons.graphic_eq,
                          size: 17, color: ring.withOpacity(0.95)),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      reciter.primary.style,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 9.5,
                          color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            reciter.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 11.5,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.count, required this.bytes, required this.onTap});

  final int count;
  final int bytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Row(
            children: [
              Icon(Icons.download_done, size: 19, color: AppColors.mutedGold),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    'متحمّل على التليفون: ${arabicDigits(count)} سورة · '
                    '${formatBytes(bytes)}',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12.5,
                        color: AppColors.textPrimary)),
              ),
              Icon(Icons.chevron_left,
                  size: 18, color: AppColors.textSecondary),
            ],
          ),
        ),
      );
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.onRetry});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 14,
                      height: 1.7,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('جرّب تاني')),
            ],
          ),
        ),
      );
}

/// «١٫٢ جيجا» / «٢٤٠ ميجا» / «٣٦٠ كيلو».
String formatBytes(int bytes) {
  if (bytes >= 1024 * 1024 * 1024) {
    return '${arabicDigits((bytes / (1024 * 1024 * 1024)).toStringAsFixed(1))} جيجا';
  }
  if (bytes >= 1024 * 1024) {
    return '${arabicDigits((bytes / (1024 * 1024)).round())} ميجا';
  }
  if (bytes >= 1024) {
    return '${arabicDigits((bytes / 1024).round())} كيلو';
  }
  return '${arabicDigits(bytes)} بايت';
}
