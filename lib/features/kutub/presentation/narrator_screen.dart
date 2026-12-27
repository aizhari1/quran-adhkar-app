import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/taqrib_book.dart';

/// Who a chain's narrator was, in the words of تقريب التهذيب.
///
/// The screen is handed a name as the isnad writes it, which is often a short
/// form — «قتادة», «الأعمش» — while the book has one entry per man under his
/// full lineage. So the name is looked up, every entry it can mean is shown,
/// and the reader chooses. Nothing here says a narrator is trustworthy or
/// otherwise in the app's voice: the book's sentence is quoted whole, and the
/// generation and death year are read out of that same sentence.
class NarratorScreen extends ConsumerWidget {
  const NarratorScreen({super.key, required this.name});

  /// The name as the isnad wrote it.
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(taqribBookProvider);
    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppBar(
        title: Text(
          'تراجم الرواة',
          style: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily, fontSize: 16),
        ),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            'تعذّر تحميل التراجم',
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 14,
                color: AppColors.textSecondary),
          ),
        ),
        data: (book) {
          final entries = book.lookup(name);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'الاسم في الإسناد',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11,
                      color: AppColors.mutedGold),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontFamily: AppTypography.quranFontFamily,
                      fontSize: 21,
                      height: 1.6,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 16),
                if (entries.isEmpty)
                  _EmptyCard(name: name)
                else ...[
                  if (entries.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'في الكتاب ${arabicDigits(entries.length)} مداخل '
                        'بالاسم ده — اختار صاحبه من الترجمة.',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
                            height: 1.7,
                            color: AppColors.textSecondary),
                      ),
                    ),
                  for (final entry in entries) _EntryCard(entry: entry),
                ],
                const SizedBox(height: 8),
                _SourceNote(book: book),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});

  final TaqribEntry entry;

  @override
  Widget build(BuildContext context) {
    // The book's own words: a companion is called صحابي, and a generation is
    // named as the book names it, including «رأس الطبقة الرابعة».
    final companion = entry.text.contains('صحابي');
    final tabaqa = companion ? null : entry.tabaqa;
    final facts = <String>[
      if (companion)
        'صحابي'
      else if (tabaqa != null && tabaqa >= 1 && tabaqa < kTabaqaWords.length)
        'الطبقة: ${kTabaqaWords[tabaqa]}',
      if (entry.death != null) 'مات سنة ${entry.death}',
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.name,
                  textAlign: TextAlign.right,
                  maxLines: 3,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                      color: AppColors.deepEmerald),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                arabicDigits(entry.number),
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11,
                    color: AppColors.mutedGold),
              ),
            ],
          ),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              facts.join(' · '),
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11.5,
                  color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            entry.text,
            textAlign: TextAlign.justify,
            style: TextStyle(
                fontFamily: AppTypography.quranFontFamily,
                fontSize: 19,
                height: 1.95,
                color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppColors.cardShadow,
      ),
      child: Text(
        'مفيش مدخل في تقريب التهذيب بالاسم ده. الإسناد بيكتب الراوي باسم '
        'مختصر، والكتاب بيدخله باسمه ولقبه كاملين، فممكن يكون الاسم في '
        'السند مش هو أول كلمتين في الترجمة.',
        style: TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: 13,
            height: 1.85,
            color: AppColors.textSecondary),
      ),
    );
  }
}

class _SourceNote extends StatelessWidget {
  const _SourceNote({required this.book});

  final TaqribBook book;

  @override
  Widget build(BuildContext context) {
    return Text(
      '${book.work} — ${book.author}. النص كاملًا كما ورد في مصدره، '
      'بلا تصرف، والتطبيق لا يضيف حكمًا على الرواة.',
      style: TextStyle(
          fontFamily: AppTypography.arabicUiFontFamily,
          fontSize: 11.5,
          height: 1.7,
          color: AppColors.textSecondary),
    );
  }
}
