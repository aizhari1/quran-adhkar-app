import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/back_text_button.dart';
import '../data/audio_library.dart';
import 'reciter_shelf.dart';

/// The audio library: the reciters, and the surahs already on the phone.
///
/// Nothing here is bundled with the app and nothing is copied from anyone's
/// pictures: a reciter is a card of type — the reader's name in our display face, the
/// style the user recites in, and a ring — and a surah becomes available offline only
/// when the reader taps its download.
class AudioLibraryScreen extends ConsumerStatefulWidget {
  const AudioLibraryScreen({super.key, this.style = ShelfStyle.grid});

  /// Which shelf shape to draw. The three new directions are rendered by the
  /// stills so a direction can be picked; the grid is what ships until then.
  final ShelfStyle style;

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
        return [for (final r in list) if (r.isEgyptianRadio) r];
      case _Shelf.major:
        return [for (final r in list) if (r.isMajor) r];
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
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: const BackTextButton(),
        leadingWidth: 96,
        title: Text('المكتبة الصوتية',
            style: TextStyle(
                fontFamily: AppTypography.classicArabic,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'اللي متحمّل',
            icon: const AppIconView(AppIcon.download, size: 20),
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
                    voices: all.where((r) => r.isEgyptianRadio).length,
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
                        label: 'قراء الإذاعة المصرية',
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
                    boxShadow: AppColors.cardShadow,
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
                              // The icon sits inside padding: the decoration's
                              // minimum applies to the slot, not to the glyph,
                              // which otherwise draws at the slot's size.
                              prefixIcon: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12),
                                child: AppIconView(AppIcon.search,
                                    size: 17, color: AppColors.textSecondary),
                              ),
                              prefixIconConstraints: const BoxConstraints(
                                  minWidth: 0, minHeight: 0),
                              // The count belongs to the field, not to the
                              // ground beside it: every other block on the page
                              // sits between the same two margins, and a number
                              // hanging outside the card read as if it fell off.
                              suffixIcon: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 13),
                                child: Text(
                                  '${arabicDigits(shown.length)} قارئ',
                                  style: TextStyle(
                                      fontFamily:
                                          AppTypography.arabicUiFontFamily,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.mutedGold),
                                ),
                              ),
                              suffixIconConstraints: const BoxConstraints(
                                  minWidth: 0, minHeight: 0),
                              border: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 13),
                            ),
                          ),
                        ),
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
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverToBoxAdapter(
                  child: ReciterShelf(
                    style: widget.style,
                    reciters: shown,
                    onOpen: (reciter) =>
                        context.push('/audio/${reciter.id}'),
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
              AppIconView(AppIcon.chevron,
                  size: 17, color: AppColors.mutedGold.withOpacity(0.9)),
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
              AppIconView(AppIcon.download, size: 17, color: AppColors.mutedGold),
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
              AppIconView(AppIcon.chevron,
                  size: 16, color: AppColors.textSecondary),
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
