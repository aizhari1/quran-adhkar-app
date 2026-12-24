import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/asma_repository.dart';

/// The names as one narration enumerates them. The app adds no meanings and no
/// virtues of its own: what is here is the promise, the list, and the source's
/// own verdict on the narration that carries the list.
class AsmaScreen extends ConsumerWidget {
  const AsmaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(asmaCollectionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('أسماء الله الحسنى')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'تعذّر تحميل الأسماء',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 15,
                  color: AppColors.textSecondary),
            ),
          ),
        ),
        data: (collection) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              sliver: SliverToBoxAdapter(child: _Header(collection: collection)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisExtent: 70,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _NameCard(
                    number: i + 1,
                    name: collection.names[i],
                  ),
                  childCount: collection.names.length,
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
  const _Header({required this.collection});

  final AsmaCollection collection;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              collection.promise,
              style: TextStyle(
                  fontFamily: AppTypography.quranFontFamily,
                  fontSize: 17,
                  height: 2.0,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 10),
            Text(
              '${collection.promiseReference} · '
              '${collection.gradesLine(collection.promiseGrades)}',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11.5,
                  height: 1.6,
                  color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            Container(height: 1, color: AppColors.glassBorder),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openNotes(context, collection),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      // The verdict lives one tap away, in the source's own
                      // words: the face names the source and nothing more.
                      child: Text(
                        'المصدر: ${collection.enumerationReference}',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12.5,
                            height: 1.5,
                            color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.info_outline,
                        size: 17, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  void _openNotes(BuildContext context, AsmaCollection collection) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NotesSheet(collection: collection),
    );
  }
}

/// The source's own words about the list, and each grader's verdict spelled
/// out. Sized to its text, capped at four fifths of the screen.
class _NotesSheet extends StatelessWidget {
  const _NotesSheet({required this.collection});

  final AsmaCollection collection;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.8;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: AppColors.parchment,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.sand,
                    borderRadius: BorderRadius.circular(2)),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        collection.enumerationReference,
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      for (final grade in collection.enumerationGrades)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '${grade.grader}: ${grade.grade}',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 13.5,
                                color: AppColors.textSecondary),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Container(height: 1, color: AppColors.glassBorder),
                      const SizedBox(height: 12),
                      for (final words in collection.imamsWords)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            '«$words»',
                            textAlign: TextAlign.justify,
                            style: TextStyle(
                                fontFamily: AppTypography.classicArabic,
                                fontSize: 16,
                                height: 2.0,
                                color: AppColors.textPrimary),
                          ),
                        ),
                      Text(
                        'الأسماء والروايات وأحكامها من المصدر نفسه، والتطبيق '
                        'لا يضيف معنى ولا فضيلة لكل اسم.',
                        textAlign: TextAlign.justify,
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
                            height: 1.7,
                            color: AppColors.textSecondary),
                      ),
                    ],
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

class _NameCard extends StatelessWidget {
  const _NameCard({required this.number, required this.name});

  final int number;
  final String name;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: Text(
                    name,
                    // A name is short and fully marked, so it takes the app's
                    // script face: Amiri closes the harakat up at this size.
                    style: TextStyle(
                        fontFamily: AppTypography.quranFontFamily,
                        fontSize: 22,
                        height: 1.9,
                        color: AppColors.textPrimary),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: 10,
              top: 5,
              child: Text(
                arabicDigits(number),
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 10.5,
                    color: AppColors.textSecondary.withOpacity(0.7)),
              ),
            ),
          ],
        ),
      );
}
