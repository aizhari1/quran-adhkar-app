import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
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
                    (context, i) => ReciterCard(reciter: shown[i]),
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

/// One reciter on the shelf.
///
/// The card is built around a portrait: the photo fills it, a scrim grades up
/// from the foot, the name sits on the scrim, and the style is a small mark in
/// the corner rather than a second label. A reciter with no photo gets a card
/// of type — his name in the display face over a drawn ground, with the same
/// mark — so the shelf never shows an empty ring.
class ReciterCard extends StatelessWidget {
  const ReciterCard({super.key, required this.reciter, this.photoUrl});

  final AudioReciter reciter;

  /// A portrait we are allowed to show. Null until a source is agreed, and the
  /// card then falls back to type rather than to a placeholder face.
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final photo = photoUrl;
    return InkWell(
      onTap: () => context.push('/audio/${reciter.id}'),
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 0.86,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (photo != null)
                Image.network(
                  photo,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _TypeGround(reciter: reciter),
                )
              else
                _TypeGround(reciter: reciter),
              if (photo != null)
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.35, 1.0],
                      colors: [Color(0x00000000), Color(0xE6101B14)],
                    ),
                  ),
                ),
              Positioned(
                top: 6,
                left: 6,
                child: _StyleMark(style: reciter.primary.style),
              ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 7,
                child: Text(
                  reciter.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11.5,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      shadows: photo != null
                          ? const [
                              Shadow(color: Color(0x99000000), blurRadius: 6)
                            ]
                          : null),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.mutedGold.withOpacity(0.45),
                          width: 1.1),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The card's ground when there is no portrait: the name's first letter set
/// large in the display face behind a wash of the app's own green, and a gold
/// rule. Drawn, not templated — two cards side by side differ because the
/// names differ.
class _TypeGround extends StatelessWidget {
  const _TypeGround({required this.reciter});

  final AudioReciter reciter;

  @override
  Widget build(BuildContext context) {
    // The family name, not the first letter: every reader here is محمد or
    // محمود, so a monogram made six identical cards. The family name differs
    // and is what a reader actually calls them.
    final words = reciter.name.split(' ').where((w) => w.isNotEmpty).toList();
    final mark = words.isEmpty ? reciter.name : words.last;
    return DecoratedBox(
      // A dark ground of its own, whatever the app's theme: the shelf is a
      // hall of readers, and the wash of green with the letter in gold is what
      // makes it read as one place rather than a row of empty cards.
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF2C4230), Color(0xFF17251E)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 16,
            right: 8,
            left: 8,
            child: Text(
              mark,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontFamily: AppTypography.classicArabic,
                  fontSize: 30,
                  height: 1.2,
                  color: const Color(0xFFE4BF71).withOpacity(0.30)),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 30,
            child: Container(
              height: 1,
              color: const Color(0xFFE4BF71).withOpacity(0.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// مرتل / مجوّد as a mark: the app's own glyph and three letters, one weight
/// with the rest of the icon set, never a second label under the name.
class _StyleMark extends StatelessWidget {
  const _StyleMark({required this.style});

  final String style;

  @override
  Widget build(BuildContext context) {
    final murattal = style.contains('مرتل');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xCC101B14),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.mutedGold.withOpacity(0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconView(
            murattal ? AppIcon.mic : AppIcon.mushafOpen,
            size: 11,
            strokeWidth: 1.5,
            color: AppColors.mutedGold,
          ),
          const SizedBox(width: 3),
          Text(
            murattal ? 'مرتل' : 'مجوّد',
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 8.5,
                height: 1.0,
                color: AppColors.mutedGold),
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
