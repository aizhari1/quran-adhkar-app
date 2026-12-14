import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/tafsir_repository.dart';

/// The tafsir for one ayah, opened over the mushaf page.
///
/// The page underneath stays Quran only: this is a sheet that comes up over it
/// and goes away again, leaving the reader on the same page, in the same place,
/// with the same chrome state.
class TafsirSheet extends StatefulWidget {
  const TafsirSheet({
    super.key,
    required this.surah,
    required this.ayah,
    required this.ayahText,
    required this.surahName,
  });

  final int surah;
  final int ayah;
  final String ayahText;
  final String surahName;

  @override
  State<TafsirSheet> createState() => _TafsirSheetState();
}

class _TafsirSheetState extends State<TafsirSheet> {
  TafsirSource _source = TafsirSource.muyassar;
  String? _text;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final source = parseTafsirSource(prefs.getString(tafsirSourceKey));
    if (!mounted) return;
    setState(() {
      _source = source;
      _loading = source != TafsirSource.off;
    });
    if (source == TafsirSource.off) return;
    final text =
        await TafsirRepository().forAyah(widget.surah, widget.ayah, source);
    if (!mounted) return;
    setState(() {
      _text = text;
      _loading = false;
    });
  }

  Future<void> _setSource(TafsirSource source) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(tafsirSourceKey, tafsirSourceId(source));
    setState(() {
      _source = source;
      _loading = source != TafsirSource.off;
      if (source == TafsirSource.off) _text = null;
    });
    if (source != TafsirSource.off) await _load();
  }

  String get _attribution => _source == TafsirSource.ibnKathir
      ? 'تفسير ابن كثير — من محتوى Quran.com'
      : 'التفسير الميسر — مجمع الملك فهد، وقف مجاني';

  @override
  Widget build(BuildContext context) {
    final heading = '${widget.surahName} · ${arabicDigits(widget.ayah)}';
    // A short tafsir should look like a note, not like a half-empty page: the
    // sheet hugs its text and only grows to four fifths of the screen, where it
    // starts scrolling.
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
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(heading,
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mutedGold)),
                    ),
                    PopupMenuButton<TafsirSource>(
                      tooltip: 'التفسير',
                      initialValue: _source,
                      onSelected: _setSource,
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: TafsirSource.muyassar,
                            child: Text('الميسر')),
                        PopupMenuItem(
                            value: TafsirSource.ibnKathir,
                            child: Text('ابن كثير')),
                        PopupMenuItem(
                            value: TafsirSource.off, child: Text('إخفاء')),
                      ],
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _source == TafsirSource.ibnKathir
                                ? 'ابن كثير'
                                : 'الميسر',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 13,
                                color: AppColors.textPrimary),
                          ),
                          const Icon(Icons.expand_more, size: 18),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.ayahText,
                        textAlign: TextAlign.justify,
                        style: TextStyle(
                            fontFamily: AppTypography.classicArabic,
                            fontSize: 20,
                            height: 2.0,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 16),
                      Container(height: 1, color: AppColors.glassBorder),
                      const SizedBox(height: 14),
                      if (_source == TafsirSource.off)
                        Text('التفسير مخفي. تقدر تشغّله من الزرار فوق.',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 13,
                                color: AppColors.textSecondary))
                      else if (_loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                              child: SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2))),
                        )
                      else if (_text == null || _text!.isEmpty)
                        Text('التفسير مش متاح للآية دي.',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 13,
                                color: AppColors.textSecondary))
                      else
                        Text(
                          _text!,
                          textAlign: TextAlign.justify,
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 15,
                              height: 1.9,
                              color: AppColors.textPrimary),
                        ),
                      if (_source != TafsirSource.off) ...[
                        const SizedBox(height: 14),
                        Text(_attribution,
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                fontSize: 11,
                                color: AppColors.textSecondary)),
                      ],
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
