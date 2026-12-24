import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/back_text_button.dart';
import '../data/kids_repository.dart';

/// ركن الأطفال: the prayer and the basics, in the Prophet's own words.
class KidsScreen extends ConsumerWidget {
  const KidsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kidsSectionProvider);
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 96,
        leading: const BackTextButton(),
        title: const Text('ركن الأطفال'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('تعذّر التحميل',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  color: AppColors.textSecondary)),
        ),
        data: (section) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الصلاة وأساسيات الدين',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedGold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      section.note,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 12,
                          height: 1.8,
                          color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
              sliver: SliverList.separated(
                itemCount: section.entries.length + 2,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  if (i == section.entries.length + 1) {
                    return const _Row(
                      title: 'قصار السور',
                      subtitle: 'الفاتحة والعصر والكوثر والنصر والإخلاص والفلق والناس، '
                          'بنصّ المصحف وتفسيره الميسر',
                      route: '/kids/surahs',
                    );
                  }
                  if (i == section.entries.length) {
                    return const _Row(
                      title: 'قصص الأنبياء',
                      subtitle: 'ثماني قصص من القرآن، آياتها بنصّ المصحف وتفسيرها '
                          'الميسر، ولا سطر فيها لم يقله القرآن',
                      route: '/kids/stories',
                    );
                  }
                  final entry = section.entries[i];
                  return _Row(
                    title: entry.title,
                    subtitle: entry.subtitle,
                    route: '/kids/entry/${entry.id}',
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.subtitle, required this.route});

  final String title;
  final String subtitle;
  final String route;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push(route),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
                            height: 1.6,
                            color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, size: 20, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      );
}

/// One entry: the steps in the narration's order, or its single passage.
class KidsEntryScreen extends ConsumerWidget {
  const KidsEntryScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kidsSectionProvider);
    return async.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => const Scaffold(body: Center(child: Text('تعذّر التحميل'))),
      data: (section) {
        final found = section.entries.where((e) => e.id == id);
        if (found.isEmpty) {
          return Scaffold(
            appBar: AppBar(
              leadingWidth: 96,
              leading: const BackTextButton(),
              title: const Text('ركن الأطفال'),
            ),
            body: const Center(child: Text('لا يوجد هذا الدرس')),
          );
        }
        final entry = found.first;
        return Scaffold(
          appBar: AppBar(
            leadingWidth: 96,
            leading: const BackTextButton(),
            title: Text(entry.title),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              if (entry.subtitle.isNotEmpty) ...[
                Text(
                  entry.subtitle,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12.5,
                      color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
              ],
              if (entry.isSequence)
                for (var i = 0; i < entry.steps.length; i++)
                  _StepCard(
                    index: i + 1,
                    last: i == entry.steps.length - 1,
                    step: entry.steps[i],
                  )
              else
                _QuoteCard(text: entry.quote, image: entry.image),
              const SizedBox(height: 18),
              Text(
                'النصّ من ${_bookName(entry.book)}، حديث '
                '${arabicDigits(entry.number)}. المقتطفات كلمات الحديث نفسه '
                'بترتيبه، بلا تصرف.',
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11.5,
                    height: 1.8,
                    color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () =>
                    context.push('/kutub/${entry.book}/by/${entry.number}'),
                icon: const Icon(Icons.menu_book_outlined, size: 18),
                label: const Text('افتح الحديث كاملًا'),
              ),
            ],
          ),
        );
      },
    );
  }
}

String _bookName(String id) => switch (id) {
      'bukhari' => 'صحيح البخاري',
      'muslim' => 'صحيح مسلم',
      'abudawud' => 'سنن أبي داود',
      'tirmidhi' => 'جامع الترمذي',
      'nasai' => 'سنن النسائي',
      'ibnmajah' => 'سنن ابن ماجه',
      _ => id,
    };

/// A step: its place in the order, the position's name, and the narration's
/// words for it. The mark is a number in a ring joined by a line — no figure of
/// a person, which this app does not draw.
class _StepCard extends StatelessWidget {
  const _StepCard({required this.index, required this.last, required this.step});

  final int index;
  final bool last;
  final KidsStep step;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: last ? 0 : 10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          decoration: BoxDecoration(
            color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The mark sits inside the card, so it cannot collide with the
              // edge at any width or text scale.
              Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.deepEmerald,
                      border: Border.all(color: AppColors.mutedGold, width: 1),
                    ),
                    child: Text(
                      arabicDigits(index),
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.cream),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.label,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mutedGold),
                    ),
                    const SizedBox(height: 6),
                    if (step.image != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          height: 220,
                          width: double.infinity,
                          child: Image.asset(
                            step.image!,
                            fit: BoxFit.contain,
                            // The card is a picture of the step, so a missing
                            // file shows nothing rather than a broken box.
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      step.text,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          fontFamily: AppTypography.quranFontFamily,
                          fontSize: 20,
                          height: 1.9,
                          color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.text, this.image});

  final String text;
  final String? image;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (image != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: Image.asset(image!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              text,
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: AppTypography.quranFontFamily,
                  fontSize: 21,
                  height: 1.95,
                  color: AppColors.textPrimary),
            ),
          ],
        ),
      );
}
