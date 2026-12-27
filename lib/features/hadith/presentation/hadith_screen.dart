import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../kutub/data/kutub_repository.dart';
import '../data/hadith_repository.dart';

/// The hadith library: the collection's own numbering, its own text, and a
/// search over that text. Nothing on this screen is written by the app.
class HadithScreen extends ConsumerStatefulWidget {
  const HadithScreen({super.key});

  @override
  ConsumerState<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends ConsumerState<HadithScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<HadithEntry> _filter(List<HadithEntry> all) {
    final q = _query.trim();
    if (q.isEmpty) return all;
    final wanted = int.tryParse(arabicToLatinDigits(q));
    return [
      for (final h in all)
        if ((wanted != null && h.number == wanted) || h.text.contains(q)) h,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(hadithCollectionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('الأحاديث')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'تعذّر تحميل الأحاديث',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 15,
                  color: AppColors.textSecondary),
            ),
          ),
        ),
        data: (collection) {
          final items = _filter(collection.hadiths);
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                sliver: SliverToBoxAdapter(child: _Header(collection: collection)),
              ),
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                sliver: SliverToBoxAdapter(child: _SixBooksDoor()),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                sliver: SliverToBoxAdapter(
                  child: TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 14,
                        color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'ابحث في نص الحديث أو برقمه',
                      hintStyle: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 13,
                          color: AppColors.textSecondary.withOpacity(0.8)),
                      prefixIcon: Center(widthFactor: 1, heightFactor: 1, child: AppIconView(AppIcon.search,
                          size: 20, color: AppColors.textSecondary)),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: Icon(Icons.close,
                                  size: 18, color: AppColors.textSecondary),
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                            ),
                      filled: true,
                      fillColor: AppColors.glassFill,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: AppColors.glassBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: AppColors.glassBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: AppColors.mutedGold),
                      ),
                    ),
                  ),
                ),
              ),
              if (items.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
                    child: Text(
                      'لا حديث بهذا البحث',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 14,
                          color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) =>
                        _HadithCard(entry: items[i]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.collection});

  final HadithCollection collection;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.mutedGold,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    collection.name,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${arabicDigits(collection.hadiths.length)} حديثًا · '
              'النص كما ورد في مصدره، بلا تصرف',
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

class _HadithCard extends StatelessWidget {
  const _HadithCard({required this.entry});

  final HadithEntry entry;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push('/hadith/${entry.number}'),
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
                    arabicDigits(entry.number),
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.cream),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    entry.opening,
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

/// The door from the forty to the six books.
///
/// The user asked to search the hadith, and the field on this screen searches the
/// forty it sits on. The six books are bundled whole and already searchable, so
/// the way in is a card above the field rather than a section further down the
/// app.
class _SixBooksDoor extends ConsumerWidget {
  const _SixBooksDoor();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shelf = ref.watch(kutubShelfProvider).valueOrNull;
    final total = shelf == null ? null : arabicThousands(shelf.total);
    return InkWell(
      onTap: () => context.push('/kutub?search=1'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.cardDark,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.mutedGold.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            AppIconView(AppIcon.search, size: 20, color: AppColors.mutedGold),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('ابحث في الكتب الستة',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                      total == null
                          ? 'البخاري ومسلم والسنن الأربعة، بحث واحد فيها كلها'
                          : 'البخاري ومسلم والسنن الأربعة، $total حديثًا، بحث '
                              'واحد فيها كلها',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 12,
                          height: 1.5,
                          color: AppColors.textSecondary)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
