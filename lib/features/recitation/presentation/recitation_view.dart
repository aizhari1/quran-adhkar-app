/// The recitation screen as pixels: the passage, the model card, the mic.
///
/// Split from the stateful screen so each of the three states the reader can
/// meet — model not on the phone, model downloading, model ready — can be
/// rendered and looked at without a phone or a network.
library;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../quran/data/surah_metadata.dart';
import '../data/recitation_scorer.dart';
import 'mushaf_recite_page.dart';

enum RecitationPhase { checking, absent, downloading, ready, failed }

/// The app counts in Arabic-Indic digits; a download figure is no exception.
String _arabicDigits(String value) => value
    .split('')
    .map((c) => c.codeUnitAt(0) >= 0x30 && c.codeUnitAt(0) <= 0x39
        ? String.fromCharCode(0x0660 + (c.codeUnitAt(0) - 0x30))
        : c)
    .join();

class RecitationView extends StatelessWidget {
  const RecitationView({
    super.key,
    required this.surahName,
    required this.ayahs,
    required this.phase,
    this.surah = 1,
    this.received = 0,
    this.total = 0,
    this.score,
    this.heard,
    this.engine,
    this.note,
    this.recording = false,
    this.busy = false,
    this.onStart,
    this.onStop,
    this.onDownload,
    this.onRetry,
    this.started = false,
    this.onStartRecite,
    this.revealed = const <int>{},
    this.currentAyah = 0,
    this.match,
    this.tajweed = false,
    this.onRestart,
    this.onNext,
  });

  /// Moves to the next ayah by hand: offered while the old listener runs,
  /// because it does not judge and he moves on himself.
  final VoidCallback? onNext;

  /// Whether the recogniser on the phone is the Quran Lab one (55.5 MB, once)
  /// rather than the sherpa model (34 MB). The card says which is coming down.
  final bool tajweed;

  /// Starts the surah over, offered once its last ayah has been recited.
  final VoidCallback? onRestart;

  /// The ayat the reader has recited, by index.
  final Set<int> revealed;

  /// The ayah he is on now.
  final int currentAyah;

  /// What the model made of the last attempt, when there was one.
  final AyahMatch? match;

  /// Whether the reader has begun: the printed page is blank until he does.
  final bool started;
  final VoidCallback? onStartRecite;

  final String? surahName;
  final List<String>? ayahs;
  final RecitationPhase phase;
  final int received;
  final int total;
  final int surah;
  final RecitationScore? score;
  final String? heard;

  /// Which recogniser answered the last take. A screen that hides this leaves
  /// the reader guessing whether the new listener or the old one heard him.
  final String? engine;
  final String? note;
  final bool recording;
  final bool busy;
  final VoidCallback? onStart;
  final VoidCallback? onStop;
  final VoidCallback? onDownload;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(surahName ?? 'قوله',
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily, fontSize: 16)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _body()),
            if (engine != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
                child: Text('المحرّك: $engine',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 11,
                        color: AppColors.mutedGold)),
              ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(note!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12.5,
                        height: 1.6,
                        color: AppColors.textSecondary)),
              ),
            _modelCard(),
            _controls(),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    final list = ayahs;
    if (list == null) return const Center(child: CircularProgressIndicator());
    // The printed page stays on screen in every state: what changes while the
    // model is missing or coming down is the card and the button, not the page
    // he is reading from.
    if (list.isEmpty) {
      return _EmptyPage(
          listening: recording, ready: phase == RecitationPhase.ready);
    }
    final page = surahByNumber(surah).pageStart;
    return Column(
      children: [
        Expanded(
          child: MushafRecitePage(
            page: page,
            surah: surah,
            ayahs: list,
            firstAyah: 1,
            revealed: revealed,
            current: currentAyah,
            started: started,
            listening: recording,
            onStart: onStartRecite ?? () {},
          ),
        ),
        if (started)
          _AyahBar(
            heard: heard,
            engine: engine,
            current: currentAyah,
            total: list.length,
            finished: revealed.contains(list.length - 1),
            match: match,
            onRestart: onRestart,
            onNext: onNext,
          ),
      ],
    );
  }

  Widget _modelCard() {
    switch (phase) {
      case RecitationPhase.checking:
        return const SizedBox(height: 4);
      case RecitationPhase.ready:
        return const SizedBox(height: 4);
      case RecitationPhase.absent:
        return _card(
          title: tajweed
              ? 'المستمع الجديد لسه مش على التليفون'
              : 'مستمع التلاوة لسه مش على التليفون',
          body: tajweed
              ? 'النموذج ٥٥٫٥ ميجا، بيتنزّل مرة واحدة على تليفونك، وبعدها بيشتغل من غير نت. '
                  'لحد ما ينزل، زرار «اقرأ» واقف لأن المستمع مش جاهز، مش لأنه عطلان.'
              : 'النموذج ٣٦٫١ ميجا، بيتنزّل مرة واحدة على تليفونك، وبعدها بيشتغل من غير نت.',
          action: FilledButton(
            onPressed: onDownload,
            child: Text(tajweed ? 'نزّل المستمع (٥٥٫٥ ميجا)' : 'نزّل النموذج (٣٦٫١ ميجا)'),
          ),
        );
      case RecitationPhase.downloading:
        final fraction = total > 0 ? (received / total).clamp(0.0, 1.0) : null;
        // Decimal megabytes, the same unit the card names the size in.
        final mb = _arabicDigits((received / 1000000).toStringAsFixed(1));
        final totalMb = _arabicDigits((total / 1000000).toStringAsFixed(1));
        return _card(
          title: 'بننزّل النموذج',
          body: total > 0 ? '$mb من $totalMb ميجا' : 'بنجهّز التنزيل…',
          action: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
                value: fraction,
                minHeight: 4,
                backgroundColor: AppColors.deepEmerald.withOpacity(0.12)),
          ),
        );
      case RecitationPhase.failed:
        return _card(
          title: 'التنزيل ما كمّلش',
          body: 'النت فصل في النص. اللي نزل محفوظ، والتنزيل بيكمّل من مكانه.',
          action: OutlinedButton(
            onPressed: onRetry,
            child: const Text('كمّل التنزيل'),
          ),
        );
    }
  }

  Widget _card(
      {required String title,
      required String body,
      required Widget action}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.cardDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.deepEmerald.withOpacity(0.16)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            Text(body,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12,
                    height: 1.6,
                    color: AppColors.textSecondary)),
            const SizedBox(height: 10),
            Align(alignment: AlignmentDirectional.centerStart, child: action),
          ],
        ),
      ),
    );
  }

  Widget _controls() {
    final ready = phase == RecitationPhase.ready;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: !ready
                  ? null
                  : (busy ? null : (recording ? onStop : onStart)),
              icon: Icon(recording ? Icons.stop : Icons.mic, size: 20),
              label: Text(recording ? 'خلصت' : 'اقرأ'),
            ),
          ),
          const SizedBox(height: 6),
          Text('صوتك بيتحلّل على التليفون، ومش بيتسجل ولا بيتبعت.',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12,
                  color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

/// What the recitation produced: the count, and the transcript as a small
/// second line, never as the page.
class _ResultBar extends StatelessWidget {
  const _ResultBar({required this.score, required this.heard});
  final RecitationScore score;
  final String? heard;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        color: AppColors.cardDark,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${score.matched} من ${score.words.length} كلمة في مكانها',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12,
                    color: AppColors.mutedGold)),
            if (heard != null && heard!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('اللي سمعه المُستمع: $heard',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 11,
                        color: AppColors.textSecondary)),
              ),
          ],
        ),
      );
}

/// The counter he sees: about the ayah he is on, not words across a page.
class _AyahBar extends StatelessWidget {
  const _AyahBar(
      {required this.current,
      required this.total,
      required this.finished,
      this.heard,
      this.engine,
      this.match,
      this.onRestart,
      this.onNext});

  final int current;
  final int total;

  /// What the recogniser heard, when it is not being scored: the phoneme model
  /// reports sounds, not a verdict, and a reader has to see them.
  final String? heard;
  final String? engine;
  final AyahMatch? match;
  final bool finished;
  final VoidCallback? onRestart;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final m = match;
    final line = finished
        ? 'خلّصت السورة، ما شاء الله.'
        : m == null
            ? null
            : (m.matched
                ? 'سمعتها — الآية اللي بعدها'
                : 'مش سامعها كاملة (${_arabicDigits('${m.covered}')} من '
                    '${_arabicDigits('${m.total}')} كلمة). أعد الآية دي.');
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: AppColors.cardDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
              'الآية ${_arabicDigits('${current + 1}')} من '
              '${_arabicDigits('$total')}',
              textDirection: TextDirection.rtl,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12,
                  color: AppColors.mutedGold)),
          if (line != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(line,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      color: AppColors.textSecondary)),
            ),
          if (heard != null && heard!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                  'اللي سمعه المُستمع${engine == null ? '' : ' ($engine)'}: $heard',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11,
                      color: AppColors.textSecondary)),
            ),
          if (finished && onRestart != null)
            TextButton(onPressed: onRestart, child: const Text('من الأول'))
          else if (!finished && onNext != null)
            TextButton(onPressed: onNext, child: const Text('التالي')),
        ],
      ),
    );
  }
}

class _EmptyPage extends StatelessWidget {
  const _EmptyPage({required this.listening, required this.ready});

  final bool listening;
  final bool ready;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(listening ? Icons.graphic_eq : Icons.menu_book_outlined,
                size: 34, color: AppColors.mutedGold),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                  listening
                      ? 'بسمعك…'
                      : (ready
                          ? 'الصفحة فاضية. اقرأ وهتلاقي الآيات بتظهر.'
                          : 'لما النموذج يخلص تنزيل، اضغط «اقرأ» واقرأ بصوتك.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 13,
                      height: 1.7,
                      color: AppColors.textSecondary)),
            ),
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
    // Every ayah of the surah is on the page, from the app's own Quran text,
    // with its tashkeel. What the model heard decides how a word is drawn, not
    // what is written: nothing here replaces the mushaf with a transcript.
    var cursor = 0;
    final rows = <Widget>[];
    for (var a = 0; a < ayahs.length; a++) {
      final words = ayahs[a].split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      final slice = score.words.skip(cursor).take(words.length).toList();
      cursor += words.length;
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Wrap(
          textDirection: TextDirection.rtl,
          alignment: WrapAlignment.end,
          runSpacing: 6,
          children: [
            for (var i = 0; i < words.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  words[i],
                  style: TextStyle(
                    fontFamily: AppTypography.quranFontFamily,
                    fontSize: 24,
                    height: 1.9,
                    color: i < slice.length &&
                            slice[i].status == WordStatus.matched
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    decoration: i < slice.length &&
                            slice[i].status == WordStatus.outOfOrder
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
        const SizedBox(height: 10),
        Container(height: 1, color: AppColors.glassBorder),
        const SizedBox(height: 10),
        Text('${score.matched} من ${score.words.length} كلمة في مكانها',
            textDirection: TextDirection.rtl,
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 12,
                color: AppColors.mutedGold)),
        if (heard != null && heard!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('اللي سمعه المُستمع: $heard',
              textDirection: TextDirection.rtl,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11,
                  height: 1.6,
                  color: AppColors.textSecondary)),
        ],
      ],
    );
  }
}
