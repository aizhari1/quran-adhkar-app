import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../hadith/presentation/hadith_text.dart';
import '../data/kutub_repository.dart';

/// One collection, in its own order and with its own numbering.
class KutubBookScreen extends ConsumerWidget {
  const KutubBookScreen({super.key, required this.book});

  final String book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kutubBookProvider(book));
    final shelf = ref.watch(kutubShelfProvider).valueOrNull;
    KutubBookInfo? known;
    for (final info in shelf?.books ?? const <KutubBookInfo>[]) {
      if (info.id == book) {
        known = info;
        break;
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(known?.nameAr ??
            async.valueOrNull?.info.nameAr ??
            'الكتب الستة'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('تعذّر تحميل الكتاب',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  color: AppColors.textSecondary)),
        ),
        data: (data) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              sliver: SliverToBoxAdapter(child: _Header(book: data)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
              sliver: SliverList.separated(
                itemCount: data.narrations.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _NarrationCard(
                  bookId: data.info.id,
                  index: i,
                  narration: data.narrations[i],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.book});

  final KutubBook book;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(18, 15, 18, 15),
        decoration: BoxDecoration(
          color: AppColors.cardDark,
          boxShadow: AppColors.cardShadow,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${arabicThousands(book.narrations.length)} حديثًا',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              '${book.info.authorAr} · النص كاملًا كما ورد في مصدره، '
              'بترقيم المصدر نفسه',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12.5,
                  height: 1.6,
                  color: AppColors.textSecondary),
            ),
          ],
        ),
      );
}

class _NarrationCard extends StatelessWidget {
  const _NarrationCard({
    required this.bookId,
    required this.index,
    required this.narration,
  });

  final String bookId;
  final int index;
  final KutubNarration narration;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push('/kutub/$bookId/$index'),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              color: AppColors.cardDark,
              boxShadow: AppColors.cardShadow,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 34),
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: AppColors.deepEmerald,
                  ),
                  child: Text(
                    arabicDigits(narration.number),
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.cream),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    splitHadith(narration.text).quoted
                        ? splitHadith(narration.text).body
                        : narration.preview,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: AppTypography.classicArabic,
                        fontSize: 18,
                        height: 1.9,
                        color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
