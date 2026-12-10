import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../settings/presentation/settings_screen.dart';
import '../../data/last_page.dart';
import '../../data/surah_metadata.dart';

final mushafProvider = FutureProvider<List<dynamic>>((ref) async =>
    jsonDecode(await rootBundle.loadString('assets/quran/quran.json'))
        as List<dynamic>);

String _digits(int n) =>
    n.toString().split('').map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)]).join();

class MushafReaderScreen extends ConsumerStatefulWidget {
  const MushafReaderScreen({super.key, this.initialPage = 1});
  final int initialPage;

  @override
  ConsumerState<MushafReaderScreen> createState() => _MushafState();
}

class _MushafState extends ConsumerState<MushafReaderScreen> {
  bool _full = false;
  late int _page = widget.initialPage.clamp(1, 604);
  late final _controller = PageController(initialPage: _page - 1);
  late double _size = ref.read(appSettingsProvider).quranFontSize;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(lastPageProvider.notifier).save(_page);
    });
  }

  void _pickJuz(List<dynamic> pages) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => GridView.count(
        crossAxisCount: 5,
        padding: const EdgeInsets.all(12),
        children: [
          for (var j = 1; j <= 30; j++)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _controller.jumpToPage(pages.indexWhere(
                    (p) => (p as List).any((a) => a[3] == j)));
              },
              child: Text('جزء ${_digits(j)}'),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(mushafProvider);
    final marked = ref.watch(bookmarksProvider).contains(_page);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: _full ? null : AppBar(
          title: Text('صفحة ${_digits(_page)}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.format_list_numbered),
              tooltip: 'الأجزاء',
              onPressed: data.hasValue ? () => _pickJuz(data.value!) : null,
            ),
            IconButton(
              icon: const Icon(Icons.text_decrease),
              onPressed: () =>
                  setState(() => _size = (_size - 2).clamp(16, 40)),
            ),
            IconButton(
              icon: const Icon(Icons.text_increase),
              onPressed: () =>
                  setState(() => _size = (_size + 2).clamp(16, 40)),
            ),
            IconButton(
              icon: Icon(marked ? Icons.bookmark : Icons.bookmark_border),
              onPressed: () =>
                  ref.read(bookmarksProvider.notifier).toggle(_page),
            ),
          ],
        ),
        body: data.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => const Center(child: Text('تعذر تحميل المصحف')),
          data: (pages) => PageView.builder(
            controller: _controller,
            itemCount: pages.length,
            onPageChanged: (i) {
              setState(() => _page = i + 1);
              ref.read(lastPageProvider.notifier).save(i + 1);
            },
            itemBuilder: (context, i) => GestureDetector(
              onTap: () => setState(() => _full = !_full),
              child: _buildPage(pages[i] as List<dynamic>),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPage(List<dynamic> ayahs) {
    final style = TextStyle(
        fontFamily: 'ScheherazadeNew',
        fontSize: _size,
        height: 2,
        color: AppColors.textOnDark);
    final blocks = <Widget>[];
    var spans = <InlineSpan>[];
    void flush() {
      if (spans.isEmpty) return;
      blocks.add(Text.rich(TextSpan(children: spans),
          textAlign: TextAlign.justify, style: style));
      spans = [];
    }

    for (final a in ayahs) {
      final surah = a[0] as int, ayah = a[1] as int;
      if (ayah == 1) {
        flush();
        blocks.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [
                Color(0x00C5A46D),
                Color(0x55C5A46D),
                Color(0x00C5A46D),
              ]),
              border: const Border.symmetric(
                  horizontal: BorderSide(color: AppColors.mutedGold))),
          child: Text('سورة ${allSurahs[surah - 1].nameArabic}',
              textAlign: TextAlign.center,
              style: style.copyWith(color: AppColors.mutedGoldLight)),
        ));
        // Al-Fatihah counts the basmala as ayah 1; At-Tawbah has none.
        if (surah != 1 && surah != 9) {
          final basmala = (ref.read(mushafProvider).value![0] as List)[0][2];
          blocks.add(Text(basmala as String,
              textAlign: TextAlign.center, style: style));
        }
      }
      spans.add(TextSpan(text: '${a[2]} '));
      spans.add(TextSpan(
          text: '\u06DD${_digits(ayah)} ',
          style: const TextStyle(color: AppColors.mutedGold)));
    }
    flush();

    const label = TextStyle(color: AppColors.mutedGold, fontSize: 14);
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: const Color(0xB30B1C18),
            border: Border.all(color: AppColors.mutedGold, width: 2),
            borderRadius: BorderRadius.circular(18)),
        child: Container(
          decoration: BoxDecoration(
              border: Border.all(color: AppColors.borderDark),
              borderRadius: BorderRadius.circular(13)),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('سورة ${allSurahs[(ayahs.first[0] as int) - 1].nameArabic}',
                        style: label),
                    Text('الجزء ${_digits(ayahs.first[3] as int)}',
                        style: label),
                  ]),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.all(14), children: [
          ...blocks,
              ]),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('﴿ ${_digits(_page)} ﴾', style: label),
            ),
          ]),
        ),
      ),
    );
  }
}
