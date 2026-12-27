import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/format/arabic_numbers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../data/ayah_map.dart';
import '../../data/quran_pages.dart';
import '../../data/surah_metadata.dart';
import '../../data/tafsir_repository.dart';

/// What an ayah on the printed page does when it is touched.
///
/// The ayah and its tafsir come up together, over the page the user is reading, so
/// the meaning is there at the same moment as the words and can be shared from
/// that same sheet. Before this, the tafsir was one more tap away and the only
/// way to share it was to leave the printed page for the text mushaf.
///
/// The page underneath stays Quran only: the sheet comes up and goes away
/// again, leaving the reader on the same page, in the same place.
class AyahActionsSheet extends ConsumerStatefulWidget {
  const AyahActionsSheet({super.key, required this.target});

  final AyahRef target;

  static Future<void> show(BuildContext context, AyahRef target) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardDark,
      showDragHandle: true,
      builder: (_) => AyahActionsSheet(target: target),
    );
  }

  @override
  ConsumerState<AyahActionsSheet> createState() => _AyahActionsSheetState();
}

class _AyahActionsSheetState extends ConsumerState<AyahActionsSheet> {
  TafsirSource _source = TafsirSource.muyassar;
  String _text = '';
  String? _tafsir;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final text = await ayahText(ref, widget.target);
    final prefs = await SharedPreferences.getInstance();
    final source = parseTafsirSource(prefs.getString(tafsirSourceKey));
    if (!mounted) return;
    setState(() {
      _text = text;
      _source = source;
      _loading = source != TafsirSource.off;
    });
    if (source == TafsirSource.off || text.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final tafsir = await TafsirRepository()
        .forAyah(widget.target.surah, widget.target.ayah, source);
    if (!mounted) return;
    setState(() {
      _tafsir = tafsir;
      _loading = false;
    });
  }

  String get _reference {
    final surahName = surahByNumber(widget.target.surah).nameArabic;
    return '$surahName · ${arabicDigits(widget.target.ayah)}';
  }

  String get _sourceName => _source == TafsirSource.ibnKathir
      ? 'تفسير ابن كثير'
      : 'التفسير الميسر';

  String get _attribution => _source == TafsirSource.ibnKathir
      ? 'تفسير ابن كثير — من محتوى Quran.com'
      : 'التفسير الميسر — مجمع الملك فهد، وقف مجاني';

  /// What goes out when the ayah is shared: the words, the meaning, and where
  /// both come from, so the person receiving it can check the source.
  String get _shareText {
    final buffer = StringBuffer(_text);
    if ((_tafsir ?? '').isNotEmpty) {
      buffer.write('\n\n$_sourceName:\n$_tafsir');
    }
    buffer.write('\n\n$_reference');
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.82;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(_reference,
                          style: AppTypography.ui(14,
                              weight: FontWeight.w600,
                              color: AppColors.mutedGold)),
                    ),
                    if (_source != TafsirSource.off)
                      Text(_sourceName,
                          style: AppTypography.ui(11,
                              color: AppColors.textMuted)),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _text.isEmpty ? '…' : _text,
                        textDirection: TextDirection.rtl,
                        style: AppTypography.quranVerse(fontSize: 20),
                      ),
                      if (_source != TafsirSource.off) ...[
                        const SizedBox(height: 14),
                        Container(height: 0.8, color: AppColors.borderLight),
                        const SizedBox(height: 12),
                        if (_loading)
                          Row(
                            children: [
                              SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                    strokeWidth: 1.4,
                                    color: AppColors.mutedGold),
                              ),
                              const SizedBox(width: 8),
                              Text('بنقرا التفسير…',
                                  style: AppTypography.ui(12,
                                      color: AppColors.textMuted)),
                            ],
                          )
                        else ...[
                          Text(
                            _tafsir ?? 'التفسير مش موجود للآية دي.',
                            textDirection: TextDirection.rtl,
                            style: AppTypography.ui(13.5,
                                height: 1.95, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 10),
                          Text(_attribution,
                              style: AppTypography.ui(10.5,
                                  color: AppColors.textMuted)),
                        ],
                      ] else ...[
                        const SizedBox(height: 12),
                        Text(
                          'التفسير مقفول من الإعدادات. افتحه من الإعدادات عشان يظهر هنا.',
                          style: AppTypography.ui(11.5,
                              color: AppColors.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Container(height: 0.8, color: AppColors.borderLight),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        context.push(
                            '/ayah?surah=${widget.target.surah}&ayah=${widget.target.ayah}&play=1');
                      },
                      icon: const Icon(Icons.play_arrow, size: 18),
                      label: const Text('شغّل من هنا'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _text.isEmpty
                          ? null
                          : () async {
                              await Clipboard.setData(
                                  ClipboardData(text: _shareText));
                              if (!context.mounted) return;
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text((_tafsir ?? '').isEmpty
                                        ? 'اتنسخت'
                                        : 'الآية والتفسير اتنسخوا')),
                              );
                            },
                      icon: const Icon(Icons.copy_all_outlined, size: 18),
                      label: Text((_tafsir ?? '').isEmpty ? 'انسخ' : 'انسخ الآية والتفسير'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _text.isEmpty
                          ? null
                          : () async {
                              Navigator.pop(context);
                              await SharePlus.instance
                                  .share(ShareParams(text: _shareText));
                            },
                      icon: const AppIconView(AppIcon.share, size: 18),
                      label: Text((_tafsir ?? '').isEmpty ? 'شارك' : 'شارك مع التفسير'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The ayah's own text, from the mushaf data the app already carries.
Future<String> ayahText(WidgetRef ref, AyahRef target) async {
  final pages = await ref.read(mushafProvider.future);
  for (final page in pages) {
    for (final entry in (page as List)) {
      final e = entry as List;
      if ((e[0] as num).toInt() == target.surah &&
          (e[1] as num).toInt() == target.ayah) {
        return e[2] as String;
      }
    }
  }
  return '';
}

/// A line that carries more than one ayah does not guess which was meant.
///
/// It offers them instead, two or three at most, each with its first words, and
/// the reader's pick goes on to the same actions sheet. The tap lands on the
/// right line; which ayah on that line is the reader's to say.
class AyahLineChoiceSheet extends ConsumerWidget {
  const AyahLineChoiceSheet({super.key, required this.candidates});

  final List<AyahRef> candidates;

  static Future<AyahRef?> show(BuildContext context, List<AyahRef> candidates) {
    return showModalBottomSheet<AyahRef>(
      context: context,
      backgroundColor: AppColors.cardDark,
      showDragHandle: true,
      builder: (_) => AyahLineChoiceSheet(candidates: candidates),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('السطر فيه ${arabicDigits(candidates.length)} آيات، اختار',
                style: AppTypography.titleLarge),
            const SizedBox(height: 6),
            ...candidates.map(
              (a) => FutureBuilder<String>(
                future: ayahText(ref, a),
                builder: (context, snap) {
                  final text = snap.data ?? '';
                  final name = surahByNumber(a.surah).nameArabic;
                  return InkWell(
                    onTap: () => Navigator.pop(context, a),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$name · ${arabicDigits(a.ayah)}',
                              style: TextStyle(
                                  color: AppColors.mutedGold,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13)),
                          if (text.isNotEmpty)
                            Text(
                              text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.rtl,
                              style: AppTypography.quranVerse(fontSize: 17),
                            ),
                        ],
                      ),
                    ),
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
