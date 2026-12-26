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

import '../data/mic_capture.dart';
import '../data/model_store.dart';
import '../data/recitation_engine.dart';
import '../data/recitation_scorer.dart';
import 'recitation_view.dart';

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
  int _current = 0;
  final Set<int> _revealed = <int>{};
  AyahMatch? _match;
  bool _busy = false;
  bool _started = false;
  String? _note;

  RecitationPhase _phase = RecitationPhase.checking;
  int _received = 0;
  int _total = RecitationModel.modelBytes;

  @override
  void initState() {
    super.initState();
    _checkModel();
  }

  Future<void> _checkModel() async {
    var ready = false;
    try {
      ready = await RecitationModel.isReady();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _phase = ready ? RecitationPhase.ready : RecitationPhase.absent);
  }

  Future<void> _download() async {
    setState(() {
      _phase = RecitationPhase.downloading;
      _received = 0;
      _total = RecitationModel.modelBytes;
      _note = null;
    });
    try {
      await RecitationModel.download(onProgress: (received, total) {
        if (!mounted) return;
        setState(() {
          _received = received;
          if (total > 0) _total = total;
        });
      });
      final ready = await RecitationModel.isReady();
      if (!mounted) return;
      setState(() {
        _phase = ready ? RecitationPhase.ready : RecitationPhase.failed;
        if (!ready) _note = 'الملف نزل بس مش مطابق. جرّب تنزّله تاني.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _phase = RecitationPhase.failed);
    }
  }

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
      _started = true;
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
      await RecitationEngine.instance.ensureLoaded();
      final text = RecitationEngine.instance.transcribe(samples);
      final ayahs = await ref.read(surahAyahsProvider(widget.surah).future);
      if (ayahs.isEmpty) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final at = _current.clamp(0, ayahs.length - 1);
      // One ayah at a time: the model is asked about this ayah only, and
      // nothing else is judged.
      final match = matchAyah(ayah: ayahs[at], heard: text);
      if (!mounted) return;
      setState(() {
        _match = match;
        _heard = text.trim();
        _score = null;
        if (match.matched) {
          _revealed.add(at);
          if (at + 1 < ayahs.length) _current = at + 1;
        }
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
    return RecitationView(
      surahName: widget.surahName,
      surah: widget.surah,
      started: _started,
      onStartRecite: _start,
      ayahs: ayahs.valueOrNull,
      phase: _phase,
      received: _received,
      total: _total,
      score: _score,
      heard: _heard,
      revealed: _revealed,
      currentAyah: _current,
      match: _match,
      note: _note,
      recording: _mic.isRecording,
      busy: _busy,
      onStart: _start,
      onStop: _stop,
      onDownload: _download,
      onRetry: _download,
    );
  }
}
