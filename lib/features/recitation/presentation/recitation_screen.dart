/// Reciting an ayah out loud, and seeing what was heard.
///
/// The page starts empty. The child recites, the microphone listens on the
/// phone, the recogniser writes what it heard, and the ayah appears word by
/// word as the words match. A word that was not heard stays a quiet gap; a
/// word said in the wrong place is marked, not punished. Nothing here is red
/// and nothing here is a verdict on tajwid: the model cannot support one.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/mic_capture.dart';
import '../data/model_store.dart';
import '../data/recitation_engine.dart';
import '../data/recitation_scorer.dart';

/// The ayahs of one surah, in order, from the bundled text.
final surahAyahsProvider =
    FutureProvider.family<List<String>, int>((ref, surah) async {
  final raw = await rootBundle.loadString('assets/quran/quran.json');
  final pages = jsonDecode(raw) as List<dynamic>;
  final out = <String>[];
  for (final page in pages) {
    for (final ayah in page as List<dynamic>) {
      final row = ayah as List<dynamic>;
      if ((row[0] as num).toInt() == surah) out.add(row[2] as String);
    }
  }
  return out;
});

class RecitationScreen extends ConsumerStatefulWidget {
  const RecitationScreen({super.key, this.surah = 1, this.surahName});

  final int surah;
  final String? surahName;

  @override
  ConsumerState<RecitationScreen> createState() => _RecitationScreenState();
}

class _RecitationScreenState extends ConsumerState<RecitationScreen> {
  final MicCapture _mic = MicCapture();
  RecitationScore? _score;
  String? _heard;
  bool _busy = false;
  String? _note;

  @override
  void dispose() {
    _mic.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _note = null;
      _score = null;
      _heard = null;
    });
    final ok = await _mic.start();
    if (!ok) {
      setState(() => _note = 'التطبيق محتاج إذن الميكروفون علشان يسمعك.');
      return;
    }
    setState(() {});
  }

  Future<void> _stop() async {
    final samples = await _mic.stop();
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      if (!await RecitationModel.isReady()) {
        if (!mounted) return;
        setState(() {
          _note = 'النموذج مش منزّل على الجهاز لسه. تنزيله ٣٤ ميجا، مرة واحدة.';
          _busy = false;
        });
        return;
      }
      await RecitationEngine.instance.ensureLoaded();
      final text = RecitationEngine.instance.transcribe(samples);
      final ayahs = await ref.read(surahAyahsProvider(widget.surah).future);
      final joined = ayahs.join(' ');
      final score = scoreRecitation(ayah: joined, heard: text);
      if (!mounted) return;
      setState(() {
        _score = score;
        _heard = text.trim();
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _note = 'تعذّر تشغيل المُستمع على الجهاز. جرّب تاني.';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ayahs = ref.watch(surahAyahsProvider(widget.surah));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.surahName ?? 'قوله',
            style: const TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily, fontSize: 16)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _body(ayahs)),
            if (_note != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(_note!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12.5,
                        height: 1.6,
                        color: AppColors.textSecondary)),
              ),
            _controls(),
          ],
        ),
      ),
    );
  }

  Widget _body(AsyncValue<List<String>> ayahs) => ayahs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) =>
            const Center(child: Text('تعذّر قراءة نص السورة')),
        data: (list) {
          final score = _score;
          if (score == null) {
            return _EmptyPage(listening: _mic.isRecording);
          }
          return _ScoredPage(ayahs: list, score: score, heard: _heard);
        },
      );

  Widget _controls() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy
                    ? null
                    : (_mic.isRecording ? _stop : _start),
                icon: Icon(_mic.isRecording ? Icons.stop : Icons.mic, size: 20),
                label: Text(_mic.isRecording ? 'خلصت' : 'اقرأ'),
              ),
            ),
            const SizedBox(height: 6),
            const Text('الصوت بيتحلّل على التليفون، ومش بيتبعت لحاجة.',
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11,
                    color: AppColors.textSecondary)),
          ],
        ),
      );
}

class _EmptyPage extends StatelessWidget {
  const _EmptyPage({required this.listening});

  final bool listening;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(listening ? Icons.graphic_eq : Icons.menu_book_outlined,
                size: 34, color: AppColors.mutedGold),
            const SizedBox(height: 12),
            Text(listening ? 'بسمعك…' : 'الصفحة فاضية. اقرأ وهتلاقي الآيات بتظهر.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 13,
                    height: 1.7,
                    color: AppColors.textSecondary)),
          ],
        ),
      );
}

class _ScoredPage extends StatelessWidget {
  const _ScoredPage(
      {required this.ayahs, required this.score, required this.heard});

  final List<String> ayahs;
  final RecitationScore score;
  final String? heard;

  @override
  Widget build(BuildContext context) {
    // Words are laid out ayah by ayah; the score is over the whole passage, so
    // the cursor walks it in the same order the ayahs are read.
    var cursor = 0;
    final rows = <Widget>[];
    for (var a = 0; a < ayahs.length; a++) {
      final count = ayahs[a].split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      final slice = score.words.skip(cursor).take(count).toList();
      cursor += count;
      if (slice.every((w) => w.status != WordStatus.matched)) continue;
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Wrap(
          textDirection: TextDirection.rtl,
          alignment: WrapAlignment.end,
          runSpacing: 6,
          children: [
            for (final word in slice)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  word.expected,
                  style: TextStyle(
                    fontFamily: AppTypography.quranFontFamily,
                    fontSize: 24,
                    height: 1.9,
                    color: word.status == WordStatus.matched
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    decoration: word.status == WordStatus.outOfOrder
                        ? TextDecoration.underline
                        : null,
                    decorationColor: AppColors.mutedGold,
                    decorationStyle: TextDecorationStyle.dotted,
                  ),
                ),
              ),
          ],
        ),
      ));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
      children: [
        ...rows,
        if (heard != null && heard!.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(height: 1, color: AppColors.glassBorder),
          const SizedBox(height: 10),
          Text('اللي سمعه المُستمع: $heard',
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11.5,
                  height: 1.7,
                  color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          Text('${score.matched} من ${score.words.length} كلمة في مكانها',
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11.5,
                  color: AppColors.mutedGold)),
        ],
      ],
    );
  }
}
