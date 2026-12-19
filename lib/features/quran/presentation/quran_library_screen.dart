import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../data/last_page.dart';
import '../data/quran_repository.dart';
import '../data/surah_metadata.dart';
import 'search_and_marks.dart';

/// The Quran tab: where he left off, then the whole mushaf, by surah or by
/// page. The ornament is a frame and a badge, never a wash behind the names.
class QuranLibraryScreen extends ConsumerStatefulWidget {
  const QuranLibraryScreen({super.key});

  @override
  ConsumerState<QuranLibraryScreen> createState() => _QuranLibraryScreenState();
}

class _QuranLibraryScreenState extends ConsumerState<QuranLibraryScreen> {
  int _tab = 0; // 0 = سورة, 1 = صفحة

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(quranRepositoryProvider);
    final lastPage = ref.watch(lastPageProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('القرآن الكريم'),
        actions: [
          IconButton(
              tooltip: 'فهرس السور',
              icon: const AppIconView(AppIcon.indexList, size: 22),
              onPressed: () =>
                  showSearch(context: context, delegate: SurahSearch())),
          IconButton(
              tooltip: 'دور في الآيات',
              icon: const AppIconView(AppIcon.search, size: 22),
              onPressed: () => context.push('/quransearch')),
        ],
      ),
      body: FutureBuilder<List<SurahMeta>>(
        future: repo.getAllSurahs(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final surahs = snapshot.data!;
          return Column(
            children: [
              _LastReadCard(page: lastPage, surahs: surahs),
              _Shortcuts(onTap: (route) => context.go(route)),
              _Segmented(
                index: _tab,
                labels: const ['سورة', 'صفحة'],
                onChanged: (i) => setState(() => _tab = i),
              ),
              Expanded(
                child: _tab == 0
                    ? ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: surahs.length,
                        itemBuilder: (context, index) {
                          final surah = surahs[index];
                          return _SurahRow(
                            surah: surah,
                            onOpen: () => context
                                .go('/mushaftext?page=${surah.pageStart}'),
                          );
                        },
                      )
                    : _PageGrid(
                        onOpen: (page) => context.go('/mushaftext?page=$page'),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// --------------------------------------------------------------- last read

class _LastReadCard extends StatelessWidget {
  const _LastReadCard({required this.page, required this.surahs});

  final int page;
  final List<SurahMeta> surahs;

  /// The surah that owns [page], so the card names what he was reading.
  String get _surahName {
    var name = surahs.isEmpty ? '' : surahs.first.nameArabic;
    for (final surah in surahs) {
      if (surah.pageStart <= page) {
        name = surah.nameArabic;
      } else {
        break;
      }
    }
    return name;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF24382B), Color(0xFF16211A)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(AppColors.isDark ? .35 : .12),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _CornerOrnament())),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(
                children: [
                  _MushafCover(),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('آخر قراءة',
                            style: AppTypography.ui(11,
                                color: const Color(0xFFD9B569))),
                        const SizedBox(height: 3),
                        Text(
                          _surahName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFF3EEE1),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text('صفحة ${arabicDigits(page)}',
                            style: AppTypography.ui(11,
                                color: const Color(0xFFB6BDA9))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => context.go('/mushaftext?page=$page'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD9B569),
                      foregroundColor: const Color(0xFF1B2A20),
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text('كمّل',
                        style: AppTypography.ui(13,
                            color: const Color(0xFF1B2A20), weight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The ornate cover: a bound mushaf, drawn rather than photographed, so it
/// holds at any size and never competes with the text next to it.
class _MushafCover extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 66,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB98F45), Color(0xFF8A683C)],
        ),
        border: Border.all(color: const Color(0xFFE7C77E), width: 1.2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 6,
            top: 6,
            bottom: 6,
            child: Container(width: 2, color: const Color(0xFF1B2A20)),
          ),
          CustomPaint(size: const Size(34, 44), painter: _CoverStar()),
        ],
      ),
    );
  }
}

class _CoverStar extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF2A3A2E).withOpacity(.65);
    final center = Offset(size.width / 2 + 4, size.height / 2);
    final side = size.width * 0.62;
    for (final turn in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(turn);
      canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: side, height: side), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CoverStar oldDelegate) => false;
}

class _CornerOrnament extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = const Color(0xFFD9B569).withOpacity(.28);
    const inset = 8.0;
    for (final corner in [
      Offset(inset, inset),
      Offset(size.width - inset, inset),
      Offset(inset, size.height - inset),
      Offset(size.width - inset, size.height - inset),
    ]) {
      canvas.drawCircle(corner, 5, paint);
      canvas.drawCircle(corner, 9, paint..strokeWidth = 0.6);
    }
  }

  @override
  bool shouldRepaint(_CornerOrnament oldDelegate) => false;
}

// ---------------------------------------------------------------- shortcuts

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.onTap});
  final void Function(String route) onTap;

  @override
  Widget build(BuildContext context) {
    const items = [
      ('المصحف', AppIcon.mushafOpen, '/mushaf'),
      ('الختمة', AppIcon.flag, '/quran/khatma'),
      ('القراء', AppIcon.mic, '/quran/reciters'),
      ('الإشارات', AppIcon.bookmark, '/quran/bookmarks'),
    ];
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: GestureDetector(
                onTap: () => onTap(item.$3),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  child: Row(children: [
                    AppIconView(item.$2,
                        size: 16, color: AppColors.mutedGold, strokeWidth: 1.5),
                    const SizedBox(width: 6),
                    Text(item.$1,
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textPrimary)),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------- tabs

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.index,
    required this.labels,
    required this.onChanged,
  });

  final int index;
  final List<String> labels;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Container(
        height: 40,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == index
                          ? AppColors.deepEmerald
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            i == index ? FontWeight.w700 : FontWeight.w500,
                        color: i == index
                            ? AppColors.warmIvory
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- surah rows

class _SurahRow extends ConsumerWidget {
  const _SurahRow({required this.surah, required this.onOpen});

  final SurahMeta surah;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarks = ref.watch(bookmarksProvider);
    final marked = bookmarks.contains(surah.pageStart);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
          child: Row(
            children: [
              _NumberBadge(number: surah.number),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      surah.nameArabic,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'ScheherazadeNew',
                        fontSize: 21,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${surah.nameTransliteration} · ${formatAyahCount(surah.ayahCount)} · ${surah.revelationArabic}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () =>
                    ref.read(bookmarksProvider.notifier).toggle(surah.pageStart),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: marked
                        ? AppColors.mutedGold.withOpacity(.16)
                        : Colors.transparent,
                    border: Border.all(
                      color: marked
                          ? AppColors.mutedGold
                          : AppColors.mutedGold.withOpacity(.28),
                    ),
                  ),
                  child: AppIconView(
                    AppIcon.bookmark,
                    size: 17,
                    filled: marked,
                    strokeWidth: 1.5,
                    color: AppColors.mutedGold
                        .withOpacity(marked ? 1 : 0.55),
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

/// The surah number in a small ornamental badge, Arabic-Indic digits.
class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 38,
      height: 38,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: const Size(38, 38), painter: _BadgePainter()),
          Text(
            arabicDigits(number),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.deepEmerald,
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final fill = Paint()..color = AppColors.mutedGold.withOpacity(.13);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = AppColors.mutedGold.withOpacity(.55);
    canvas.drawCircle(center, size.width / 2 - 1, fill);
    // An eight-point ring: two squares, the app's one repeated motif.
    final side = size.width * 0.62;
    for (final turn in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(turn);
      canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: side, height: side), line);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BadgePainter oldDelegate) => false;
}

// ------------------------------------------------------------- page grid

class _PageGrid extends StatelessWidget {
  const _PageGrid({required this.onOpen});
  final void Function(int page) onOpen;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisExtent: 52,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: 604,
      itemBuilder: (context, i) {
        final page = i + 1;
        return GestureDetector(
          onTap: () => onOpen(page),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.glassBorder),
            ),
            alignment: Alignment.center,
            child: Text(
              arabicDigits(page),
              style: TextStyle(fontSize: 13, color: AppColors.textPrimary),
            ),
          ),
        );
      },
    );
  }
}
