import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/seerah_repository.dart';

/// One of the three books, its narrations in the book's own order with their
/// numbers. The reader can step back to the path from the app bar.
class SeerahBookScreen extends ConsumerWidget {
  const SeerahBookScreen({super.key, required this.book});

  final int book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(seerahProvider);
    return async.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => const Scaffold(body: Center(child: Text('تعذّر التحميل'))),
      data: (collection) {
        final found = collection.books.where((b) => b.book == book);
        if (found.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('السيرة النبوية')),
            body: const Center(child: Text('لا كتاب بهذا الرقم')),
          );
        }
        final current = found.first;
        return Scaffold(
          appBar: AppBar(
            title: Text('كتاب ${current.name}'),
          ),
          body: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    '${collection.source} · ${arabicDigits(current.narrations.length)} حديثًا '
                    'بترتيب الكتاب وأرقامه',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12,
                        height: 1.6,
                        color: AppColors.textSecondary),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverList.separated(
                  itemCount: current.narrations.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _NarrationCard(
                    book: current,
                    narration: current.narrations[i],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NarrationCard extends StatelessWidget {
  const _NarrationCard({required this.book, required this.narration});

  final SeerahBook book;
  final SeerahNarration narration;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push('/seerah/${book.book}/${narration.number}'),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.deepEmerald,
                  ),
                  child: Text(
                    arabicDigits(narration.number),
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.cream),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    narration.preview,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: AppTypography.classicArabic,
                        fontSize: 17,
                        height: 1.9,
                        color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Icon(Icons.chevron_right,
                      size: 20, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      );
}
