import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/qasas_repository.dart';

/// Bukhari's كتاب أحاديث الأنبياء, the third layer of the section. It reads the
/// way السيرة reads, because it is the same book: the book, then its
/// narrations in their own order, then one narration whole.
class QasasAnbiyaScreen extends ConsumerWidget {
  const QasasAnbiyaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(qasasProvider);
    return async.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => const Scaffold(body: Center(child: Text('تعذّر التحميل'))),
      data: (collection) => Scaffold(
        appBar: AppBar(title: Text('كتاب ${collection.hadithBookName}')),
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'صحيح البخاري · '
                  '${arabicDigits(collection.narrations.length)} حديثًا '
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
                itemCount: collection.narrations.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _NarrationCard(
                  narration: collection.narrations[i],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NarrationCard extends StatelessWidget {
  const _NarrationCard({required this.narration});

  final QasasNarration narration;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push('/qasas/anbiya/${narration.number}'),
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

/// One narration whole, with its number and its place in the book.
class QasasAnbiyaNarrationScreen extends ConsumerWidget {
  const QasasAnbiyaNarrationScreen({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(qasasProvider);
    return async.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => const Scaffold(body: Center(child: Text('تعذّر التحميل'))),
      data: (collection) {
        final index = collection.narrations
            .indexWhere((n) => n.number == number);
        if (index < 0) {
          return Scaffold(
            appBar: AppBar(title: Text('كتاب ${collection.hadithBookName}')),
            body: const Center(child: Text('لا حديث بهذا الرقم')),
          );
        }
        final narration = collection.narrations[index];
        return Scaffold(
          appBar: AppBar(title: Text('كتاب ${collection.hadithBookName}')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.deepEmerald,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'حديث ${arabicDigits(narration.number)}',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.cream),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${arabicDigits(index + 1)} من '
                      '${arabicDigits(collection.narrations.length)}',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 11.5,
                          color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  narration.text,
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                      fontFamily: AppTypography.classicArabic,
                      fontSize: 21,
                      height: 2.05,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 24),
                Container(height: 1, color: AppColors.glassBorder),
                const SizedBox(height: 12),
                Text(
                  'صحيح البخاري — كتاب ${collection.hadithBookName}، '
                  'حديث ${arabicDigits(narration.number)}. النص كاملًا كما ورد '
                  'في مصدره، بإسناده، بلا تصرف.',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      height: 1.7,
                      color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (index > 0)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.pushReplacement(
                              '/qasas/anbiya/${collection.narrations[index - 1].number}'),
                          icon: const Icon(Icons.chevron_left, size: 18),
                          label: const Text('السابق'),
                        ),
                      ),
                    if (index > 0 && index < collection.narrations.length - 1)
                      const SizedBox(width: 10),
                    if (index < collection.narrations.length - 1)
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => context.pushReplacement(
                              '/qasas/anbiya/${collection.narrations[index + 1].number}'),
                          icon: const Icon(Icons.chevron_right, size: 18),
                          label: const Text('التالي'),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
