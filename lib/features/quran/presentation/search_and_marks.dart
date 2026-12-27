import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_icons.dart';
import '../data/last_page.dart';
import '../data/surah_metadata.dart';

/// Lets "البقره" or "الانعام" match the written names.
String _plain(String s) => s
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

class SurahSearch extends SearchDelegate<void> {
  SurahSearch() : super(searchFieldLabel: 'اسم السورة أو رقمها');

  @override
  ThemeData appBarTheme(BuildContext context) => Theme.of(context)
      .copyWith(scaffoldBackgroundColor: const Color(0xFF0A1F1A));

  @override
  List<Widget> buildActions(BuildContext context) =>
      [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];

  @override
  Widget buildLeading(BuildContext context) =>
      BackButton(onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => buildSuggestions(context);

  @override
  Widget buildSuggestions(BuildContext context) {
    final t = _plain(query.trim().toLowerCase());
    final found = allSurahs.where((s) =>
        _plain(s.nameArabic).contains(t) ||
        s.nameTransliteration.toLowerCase().contains(t) ||
        '${s.number}' == t);
    return ListView(children: [
      for (final s in found)
        ListTile(
          title: Text(s.nameArabic),
          subtitle: Text('صفحة ${s.pageStart}'),
          onTap: () {
            final router = GoRouter.of(context);
            close(context, null);
            router.go('/mushaf?page=${s.pageStart}');
          },
        ),
    ]);
  }
}

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = ref.watch(bookmarksProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('الإشارات')),
      body: pages.isEmpty
          ? const Center(child: Text('اضغط علامة الحفظ في المصحف لإضافة إشارة'))
          : ListView(children: [
              for (final p in pages)
                ListTile(
                  leading: const Icon(Icons.bookmark),
                  title: Text('صفحة $p'),
                  onTap: () => context.push('/mushaf?page=$p'),
                  trailing: IconButton(
                    icon: const AppIconView(AppIcon.trash),
                    onPressed: () =>
                        ref.read(bookmarksProvider.notifier).toggle(p),
                  ),
                ),
            ]),
    );
  }
}
