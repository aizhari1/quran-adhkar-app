import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/seerah_repository.dart';

/// One narration, whole: its number, its isnad and its matn as the source
/// prints them, and where it sits in the path.
class SeerahNarrationScreen extends ConsumerWidget {
  const SeerahNarrationScreen({
    super.key,
    required this.book,
    required this.number,
  });

  final int book;
  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(seerahProvider);
    return async.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => const Scaffold(body: Center(child: Text('تعذّر التحميل'))),
      data: (collection) {
        final foundBook = collection.books.where((b) => b.book == book);
        if (foundBook.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('السيرة النبوية')),
            body: const Center(child: Text('لا حديث بهذا الرقم')),
          );
        }
        final current = foundBook.first;
        final found = current.narrations.where((n) => n.number == number);
        if (found.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: Text('كتاب ${current.name}')),
            body: const Center(child: Text('لا حديث بهذا الرقم')),
          );
        }
        final narration = found.first;
        final position =
            current.narrations.indexWhere((n) => n.number == number);
        return Scaffold(
          appBar: AppBar(
            title: Text('كتاب ${current.name}'),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Where the reader is: book, narration number, and the user's place
                // in the book.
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
                      '${arabicDigits(position + 1)} من '
                      '${arabicDigits(current.narrations.length)}',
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
                  '${collection.source} — كتاب ${current.name}، '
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
                    if (position > 0)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.pushReplacement(
                              '/seerah/$book/${current.narrations[position - 1].number}'),
                          icon: const Icon(Icons.chevron_left, size: 18),
                          label: const Text('السابق'),
                        ),
                      ),
                    if (position > 0 && position < current.narrations.length - 1)
                      const SizedBox(width: 10),
                    if (position < current.narrations.length - 1)
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => context.pushReplacement(
                              '/seerah/$book/${current.narrations[position + 1].number}'),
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
