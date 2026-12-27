import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/hadith_fields.dart';
import '../data/kutub_repository.dart';
import '../data/hadith_grading.dart';

/// One narration, whole.
///
/// The body is the source's text end to end, isnad included, at a size and
/// leading chosen for reading rather than for fitting. السابق and التالي step
/// through the same book in its own order, so a reader who came from a search
/// result stays in the book they landed in.
class KutubHadithScreen extends ConsumerWidget {
  const KutubHadithScreen({
    super.key,
    required this.book,
    this.index,
    this.number,
  });

  final String book;

  /// The narration's position in its book, when the reader came from the book's
  /// list or a search result.
  final int? index;

  /// The collection's own number, when the reader came from a citation (the
  /// children's corner cites by number, not by position).
  final String? number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kutubBookProvider(book));
    return async.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => const Scaffold(body: Center(child: Text('تعذّر التحميل'))),
      data: (data) {
        var at = index;
        if (at == null && number != null) {
          final found = data.narrations.indexWhere((n) => n.number == number);
          at = found < 0 ? null : found;
        }
        if (at == null || at < 0 || at >= data.narrations.length) {
          return Scaffold(
            appBar: AppBar(title: Text(data.info.nameAr)),
            body: const Center(child: Text('لا نص في هذا الموضع')),
          );
        }
        final position = at;
        final narration = data.narrations[position];
        final narrator = narratorOf(narration.text);
        final grade = gradeOf(narration.text);
        return Scaffold(
          appBar: AppBar(
            title: Text(
              data.info.nameAr,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily, fontSize: 16),
            ),
            actions: [
              IconButton(
                tooltip: 'مشاركة',
                icon: const AppIconView(AppIcon.share, size: 20),
                onPressed: () => SharePlus.instance.share(ShareParams(
                  text: '${narration.text}\n\n'
                      '— ${data.info.nameAr}، ${arabicDigits(narration.number)}. '
                      'النص كما ورد في مصدره.',
                )),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${data.info.authorAr} · الحديث '
                  '${arabicDigits(narration.number)} من '
                  '${arabicThousands(data.narrations.length)}',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      color: AppColors.mutedGold),
                ),
                if (narrator != null || grade != null) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      if (narrator != null)
                        _Fact(
                          label: 'الراوي',
                          value: narrator,
                          note: 'آخر من سمّاه الإسناد · الترجمة',
                          onTap: () => context.push(
                              '/rijal?name=${Uri.encodeComponent(narrator)}'),
                        ),
                      if (grade != null)
                        _Fact(
                          label: 'الحكم',
                          value: grade,
                          note: 'بنصّ المصدر',
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  narration.text,
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                      fontFamily: AppTypography.quranFontFamily,
                      fontSize: 22,
                      height: 2.0,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 20),
                _GradingSection(
                    book: book,
                    number: int.tryParse(narration.number) ?? -1),
                const SizedBox(height: 20),
                Container(height: 1, color: AppColors.glassBorder),
                const SizedBox(height: 12),
                Text(
                  '${data.info.nameAr} — النسخة العربية. النص كاملًا كما ورد '
                  'في مصدره، بإسناده، بلا تصرف، وبترقيم المصدر نفسه.',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      height: 1.7,
                      color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    dorarSearchUri(dorarQueryOf(narration.text)),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('الحكم والدرجة في الدرر السنية'),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (position > 0)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context
                              .pushReplacement('/kutub/$book/${position - 1}'),
                          icon: const Icon(Icons.chevron_left, size: 18),
                          label: const Text('السابق'),
                        ),
                      ),
                    if (position > 0 && position < data.narrations.length - 1)
                      const SizedBox(width: 10),
                    if (position < data.narrations.length - 1)
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => context
                              .pushReplacement('/kutub/$book/${position + 1}'),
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

/// One of the two facts the text itself gives: a label, the words, and where
/// they were read from, so the reader can tell the app's reading from the
/// book's own sentence.
class _Fact extends StatelessWidget {
  const _Fact({
    required this.label,
    required this.value,
    required this.note,
    this.onTap,
  });

  final String label;
  final String value;
  final String note;

  /// When the fact opens something else, such as the narrator's entry in
  /// تقريب التهذيب.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label · $note',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11,
                  color: AppColors.mutedGold)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
        ],
      ),
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: card,
    );
  }
}

/// The scholars' opinions on this hadith, from the table the app ships.
///
/// Every scholar is listed, never one chosen verdict, and the two Sahihs get a
/// line about the book rather than a per-hadith grade: the published data
/// carries none for them, and a label invented here would be a claim about the
/// religion that nothing backs.
class _GradingSection extends StatelessWidget {
  const _GradingSection({required this.book, required this.number});

  final String book;
  final int number;

  static const _twoSahihs = {'bukhari', 'muslim'};

  @override
  Widget build(BuildContext context) => FutureBuilder<HadithGrading>(
        future: HadithGrading.load(),
        builder: (context, snapshot) {
          final grading = snapshot.data;
          if (grading == null) return const SizedBox.shrink();
          final style = TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: 12,
              height: 1.7,
              color: AppColors.textSecondary);
          if (_twoSahihs.contains(book)) {
            return Text(
              'من الصحيحين: البخاري ومسلم أصحّ كتابين بعد كتاب الله، '
              'وأحاديثهما متلقّاة بالقبول. البيانات المنشورة لا تحمل حكمًا '
              'لكل حديث فيهما، فما فيهم حكمٌ نضعه من عندنا.',
              style: style,
            );
          }
          final rows = grading.forHadith(book, number);
          if (rows.isEmpty) {
            return Text(
              'مفيش حكم منشور للحديث ده في البيانات اللي مع التطبيق. '
              'تقدر تدور عليه في الدرر السنية من الزرار اللي تحت.',
              style: style,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('أحكام المحدّثين',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      color: AppColors.mutedGold)),
              const SizedBox(height: 6),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 132,
                        child: Text(arabicScholar(row.scholar),
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 12,
                                color: AppColors.textSecondary)),
                      ),
                      Expanded(
                        child: Text(arabicGrade(row.grade),
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 2),
              Text('الحكم كما في بيانات المصدر، لكل محدّث رأيه.',
                  style: style.copyWith(fontSize: 12)),
            ],
          );
        },
      );
}
