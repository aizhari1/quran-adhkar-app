import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/kutub_repository.dart';

/// The six books: what is bundled, and one search across all of it.
///
/// The search is the reason the six are here together. It compares on the
/// diacritic-free form of the text but shows the source's own words around the
/// match, so a result reads as the narration reads.
class KutubScreen extends ConsumerStatefulWidget {
  const KutubScreen({super.key, this.focusSearch = false});

  /// Opened from the hadith section's search door: the field is ready for a
  /// query instead of waiting to be found.
  final bool focusSearch;

  @override
  ConsumerState<KutubScreen> createState() => _KutubScreenState();
}

class _KutubScreenState extends ConsumerState<KutubScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<KutubHit>? _hits;
  bool _searching = false;
  int _run = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _hits = null;
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 260), () => _run2(trimmed));
  }

  Future<void> _run2(String query) async {
    final mine = ++_run;
    final hits = await ref.read(kutubLibraryProvider).search(query);
    if (!mounted || mine != _run) return;
    setState(() {
      _hits = hits;
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ref.watch(kutubShelfProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('الكتب الستة')),
      body: shelf.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'تعذّر تحميل الكتب',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 15,
                  color: AppColors.textSecondary),
            ),
          ),
        ),
        data: (data) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              sliver: SliverToBoxAdapter(
                child: _SearchField(
                  controller: _search,
                  autofocus: widget.focusSearch,
                  hint: 'ابحث في الكتب الستة',
                  query: _query,
                  onChanged: _onChanged,
                  onClear: () {
                    _search.clear();
                    _onChanged('');
                  },
                ),
              ),
            ),
            if (_query.trim().isEmpty)
              ..._shelfSlivers(data)
            else if (_searching && _hits == null)
              SliverToBoxAdapter(child: _Searching(total: data.total))
            else
              ..._resultSlivers(_hits ?? const []),
          ],
        ),
      ),
    );
  }

  List<Widget> _shelfSlivers(KutubShelf shelf) => [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          sliver: SliverToBoxAdapter(child: _Header(shelf: shelf)),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
          sliver: SliverList.separated(
            itemCount: shelf.books.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _BookRow(book: shelf.books[i]),
          ),
        ),
        if (shelf.compilations.isNotEmpty) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Text(
                    'كتب أخرى',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'بترقيمها الخاص، خارج مجموع الستة',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 12,
                          color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
            sliver: SliverList.separated(
              itemCount: shelf.compilations.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) =>
                  _BookRow(book: shelf.compilations[i]),
            ),
          ),
        ],
      ];

  List<Widget> _resultSlivers(List<KutubHit> hits) => [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          sliver: SliverToBoxAdapter(
            child: Text(
              hits.isEmpty
                  ? 'لا نص فيه هذا اللفظ'
                  : hits.length >= 300
                      ? 'أول ${arabicDigits(300)} نتيجة'
                      : '${arabicDigits(hits.length)} نتيجة',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12.5,
                  color: AppColors.textSecondary),
            ),
          ),
        ),
        if (hits.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
            sliver: SliverToBoxAdapter(
              child: Text(
                'البحث يتجاهل التشكيل وأشكال الألف، فاكتب الكلمة كما تنطقها.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12.5,
                    height: 1.7,
                    color: AppColors.textSecondary),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
            sliver: SliverList.separated(
              itemCount: hits.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _HitCard(hit: hits[i]),
            ),
          ),
      ];
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.query,
    required this.onChanged,
    required this.onClear,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        autofocus: autofocus,
        style: TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: 14,
            color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: 13,
              color: AppColors.textSecondary.withOpacity(0.8)),
          prefixIcon: Center(widthFactor: 1, heightFactor: 1, child: AppIconView(AppIcon.search, size: 20, color: AppColors.textSecondary)),
          suffixIcon: query.isEmpty
              ? null
              : IconButton(
                  icon: Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                  onPressed: onClear,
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
      );
}

class _Header extends StatelessWidget {
  const _Header({required this.shelf});

  final KutubShelf shelf;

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
                    'الكتب الستة كاملة في التطبيق',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${arabicThousands(shelf.total)} حديثًا · '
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

class _BookRow extends StatelessWidget {
  const _BookRow({required this.book});

  final KutubBookInfo book;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push('/kutub/${book.id}'),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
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
                        book.nameAr,
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        book.note == null
                            ? '${book.authorAr} · ${arabicThousands(book.count)} حديثًا'
                            : '${book.authorAr} · ${arabicThousands(book.count)} حديثًا · ترقيم ${book.numbering ?? ""}',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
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

class _HitCard extends StatelessWidget {
  const _HitCard({required this.hit});

  final KutubHit hit;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push('/kutub/${hit.book.id}/${hit.index}'),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
            decoration: BoxDecoration(
              color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${hit.book.nameAr} · الحديث ${arabicDigits(hit.number)}',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedGold),
                ),
                const SizedBox(height: 7),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: hit.before),
                    TextSpan(
                      text: hit.match,
                      style: TextStyle(
                          color: AppColors.mutedGold,
                          fontWeight: FontWeight.w600),
                    ),
                    TextSpan(text: hit.after),
                  ]),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontFamily: AppTypography.quranFontFamily,
                      fontSize: 19,
                      height: 1.95,
                      color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Searching extends StatelessWidget {
  const _Searching({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.mutedGold),
            ),
            const SizedBox(width: 10),
            Text(
              'يبحث في ${arabicThousands(total)} حديثًا…',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12.5,
                  color: AppColors.textSecondary),
            ),
          ],
        ),
      );
}
