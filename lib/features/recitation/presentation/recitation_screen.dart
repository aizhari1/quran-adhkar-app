/// Reciting an ayah out loud, and seeing what was heard.
///
/// The page starts empty. The child recites, the microphone listens on the
/// phone, the recogniser writes what it heard, and the ayah appears word by
/// word as the words match. A word that was not heard stays a quiet gap; a
/// word said in the wrong place is marked, not punished. Nothing here is red
/// and nothing here is a verdict on tajwid: the model cannot support one.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/mic_capture.dart';
import '../data/model_store.dart';
import '../data/recitation_engine.dart';
import '../data/quran_phonemes.dart';
import '../data/recitation_scorer.dart';
import '../data/tajweed_engine.dart';
import '../data/tajweed_match.dart';
import 'recitation_view.dart';

/// The Quran Lab recogniser is off unless the build turns it on, and the
/// sherpa model stays the live path until the new one is seen working.
const bool kTajweedV4 = bool.fromEnvironment('TAJWEED_V4');

/// Set once the new model has been opened on this phone.
const String _kTajweedReady = 'recitation.tajweed_ready';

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
  bool _tajweed = false;

  /// The phoneme recogniser is the one the screen is using, and its name as
  /// the reader sees it.
  bool _phoneme = false;
  String? _engine;

  /// What the last take held: samples, and the loudest and mean level.
  int _take = 0;
  (double peak, double mean) _levelsOfTake = (0, 0);

  /// The Quran Lab model is 55.5 MB over the network.
  static const int _tajweedBytes = 55 * 1000 * 1000;

  @override
  void initState() {
    super.initState();
    _checkModel();
  }

  Future<void> _checkModel() async {
    if (kTajweedV4) {
      var available = false;
      try {
        available = await TajweedEngine.instance.available();
      } catch (_) {}
      if (available) {
        var opened = false;
        try {
          final prefs = await SharedPreferences.getInstance();
          opened = prefs.getBool(_kTajweedReady) ?? false;
        } catch (_) {}
        if (!mounted) return;
        setState(() {
          _tajweed = true;
          _total = _tajweedBytes;
          _phase = opened ? RecitationPhase.ready : RecitationPhase.absent;
        });
        return;
      }
    }
    if (kPhonemeEngine) {
      var ready = false;
      try {
        ready = await PhonemeModel.isReady();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _phoneme = true;
        _total = PhonemeModel.modelBytes;
        _phase = ready ? RecitationPhase.ready : RecitationPhase.absent;
      });
      return;
    }
    var ready = false;
    try {
      ready = await RecitationModel.isReady();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _phase = ready ? RecitationPhase.ready : RecitationPhase.absent);
  }

  Future<void> _download() async {
    if (_tajweed) {
      setState(() {
        _phase = RecitationPhase.downloading;
        _received = 0;
        _total = _tajweedBytes;
        _note = null;
      });
      try {
        await TajweedEngine.instance.prepare(onProgress: (done, total) {
          if (!mounted) return;
          setState(() {
            _received = done;
            if (total > 0) _total = total;
          });
        });
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(_kTajweedReady, true);
        } catch (_) {}
        if (!mounted) return;
        setState(() => _phase = RecitationPhase.ready);
      } catch (error) {
        if (!mounted) return;
        final code = error is TajweedUnavailable ? ' [${error.code}]' : '';
        setState(() {
          _tajweed = false;
          _phase = RecitationPhase.checking;
          _note = 'المستمع الجديد ما نزلش$code. رجعت للمستمع القديم.';
        });
        await _checkModel();
      }
      return;
    }
    if (_phoneme) {
      setState(() {
        _phase = RecitationPhase.downloading;
        _received = 0;
        _total = PhonemeModel.modelBytes;
        _note = null;
      });
      try {
        await PhonemeModel.download(onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            if (total > 0) _total = total;
          });
        });
        final ok = await PhonemeModel.isReady();
        if (!mounted) return;
        setState(() {
          _phase = ok ? RecitationPhase.ready : RecitationPhase.failed;
          if (!ok) _note = 'الملف نزل بس مش مطابق. جرّب تنزّله تاني.';
        });
        if (ok) return;
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _phoneme = false;
          _note = 'موديل الفونيمات ما نزلش. رجعت للمستمع القديم.';
        });
        await _checkModel();
        return;
      }
    }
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

  /// He moves to the next ayah himself while the old model is the listener.
  void _next() {
    final ayahs = ref.read(surahAyahsProvider(widget.surah)).valueOrNull;
    if (ayahs == null || ayahs.isEmpty) return;
    setState(() {
      final at = _current.clamp(0, ayahs.length - 1);
      _revealed.add(at);
      if (at + 1 < ayahs.length) _current = at + 1;
      _match = null;
      _heard = null;
      _note = null;
    });
  }

  /// Back to the first ayah with a blank page.
  void _restart() {
    setState(() {
      _current = 0;
      _revealed.clear();
      _match = null;
      _heard = null;
      _note = null;
      _started = false;
    });
  }

  @override
  void didUpdateWidget(RecitationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another surah starts from its own first ayah.
    if (oldWidget.surah != widget.surah) _restart();
  }

  @override
  void dispose() {
    _mic.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    // The page's own «ابدأ التلاوة» is on screen while the model is still
    // coming down; it says why rather than opening a take nothing can read.
    if (_phase != RecitationPhase.ready) {
      setState(() => _note = 'المستمع لسه مش جاهز. نزّله الأول، وبعدها اقرأ.');
      return;
    }
    setState(() {
      _note = null;
      _score = null;
      _heard = null;
      _match = null;
      _started = true;
    });
    final ok = await _mic.start();
    if (!ok) {
      setState(() => _note = 'التطبيق محتاج إذن الميكروفون علشان يسمعك.');
      return;
    }
    setState(() {});
  }

  /// The loudest sample and the mean level of what the microphone gave, so a
  /// take of silence can be told from speech before any model is asked.
  static (double peak, double mean) _levels(Float32List samples) {
    if (samples.isEmpty) return (0, 0);
    var peak = 0.0;
    var sum = 0.0;
    for (final s in samples) {
      final v = s.abs();
      if (v > peak) peak = v;
      sum += v * v;
    }
    return (peak, math.sqrt(sum / samples.length));
  }

  Future<void> _stop() async {
    final samples = await _mic.stop();
    if (!mounted) return;
    _take = samples.length;
    _levelsOfTake = _levels(samples);
    setState(() => _busy = true);
    // The phoneme model is the one he is testing: when it is on the phone it
    // answers, and the SDK path keeps for the build that has no model yet.
    final phonemeReady = _phoneme && await PhonemeModel.isReady();
    if (!phonemeReady && _tajweed && await _stopTajweed(samples)) return;
    await _stopSherpa(samples);
  }

  Future<void> _stopSherpa(Float32List samples) async {
    try {
      String text;
      if (_phoneme && await PhonemeModel.isReady()) {
        await PhonemeEngine.instance.ensureLoaded();
        text = PhonemeEngine.instance.transcribe(samples);
        _engine = 'فونيمات';
      } else {
        await RecitationEngine.instance.ensureLoaded();
        text = RecitationEngine.instance.transcribe(samples);
        _engine = 'المستمع القديم';
      }
      final ayahs = await ref.read(surahAyahsProvider(widget.surah).future);
      if (ayahs.isEmpty) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      // With the phoneme model the verdict has a reference in the model's own
      // alphabet, so the ayah can be judged word by word. Without it the old
      // model is not trusted with a verdict at all: it drops what it is unsure
      // of, and telling a correct recitation that it missed words is worse
      // than saying nothing.
      AyahMatch? match;
      String? note;
      if (_phoneme) {
        final at = _current.clamp(0, ayahs.length - 1);
        final phonemes = await QuranPhonemes.load();
        final expected = phonemes.wordsFor(widget.surah, at + 1);
        if (expected.isNotEmpty) {
          final verdict = comparePhonemes(
            expectedWords: expected,
            heard: phonemes.alphabet.tokenize(text.trim()),
          );
          match = AyahMatch(
            matched: verdict.heardWhole,
            covered: verdict.covered,
            total: verdict.words,
          );
          if (!verdict.heardWhole) {
            final words = ayahs[at]
                .split(RegExp(r'\s+'))
                .where((w) => w.isNotEmpty)
                .toList();
            final missing = verdict.missed
                .where((i) => i < words.length)
                .map((i) => words[i])
                .join('، ');
            note = missing.isEmpty
                ? null
                : 'اللي مسمعناهوش: $missing';
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _match = match;
        _note = note;
        _heard = text.trim();
        _score = null;
        _busy = false;
        if (match != null && match.matched) {
          _revealed.add(_current.clamp(0, ayahs.length - 1));
          if (_current + 1 < ayahs.length) _current = _current + 1;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _note = 'تعذّر تشغيل المُستمع على الجهاز. جرّب تاني.';
        _busy = false;
      });
    }
  }

  /// The new path: the sounds the model heard, against the ayah's expected
  /// sounds. What is said back is what was heard, never a ruling.
  Future<bool> _stopTajweed(Float32List samples) async {
    try {
      final ayahs = await ref.read(surahAyahsProvider(widget.surah).future);
      if (ayahs.isEmpty) {
        if (mounted) setState(() => _busy = false);
        return true;
      }
      final at = _current.clamp(0, ayahs.length - 1);
      final heard = await TajweedEngine.instance.recognize(samples);
      final expected = await TajweedEngine.instance
          .units(surah: widget.surah, ayah: at + 1);
      final match = matchUnits(
        expected: expected.units,
        heard: heard.map((t) => t.id).toList(growable: false),
        wordBar: expected.wordBar,
      );
      if (!mounted) return true;
      // What the model actually heard, so a wrong answer can be told from a
      // model that did not hear him at all.
      final names = heard.take(14).map((t) => t.name).join(' ');
      final seconds = (_take / 16000).toStringAsFixed(1);
      final level = 'الصوت: $_take عينة ($seconds ث)، أعلى '
          '${_levelsOfTake.$1.toStringAsFixed(2)}، متوسط '
          '${_levelsOfTake.$2.toStringAsFixed(3)}';
      final note = match.matched
          ? null
          : (heard.isEmpty
              ? 'المستمع ما رجّعش أصوات. $level'
              : 'سمع ${heard.length} صوت من ${expected.units.length} متوقع: '
                  '$names — $level');
      setState(() {
        _match = match;
        _heard = null;
        _score = null;
        _note = note;
        if (match.matched) {
          _revealed.add(at);
          if (at + 1 < ayahs.length) _current = at + 1;
        }
        _busy = false;
      });
      return true;
    } catch (error) {
      // The new listener did not answer: the take goes to the sherpa model
      // instead, so a failure here costs the new check and not the recitation.
      if (!mounted) return false;
      setState(() {
        _tajweed = false;
        _note = _whyNot(error);
      });
      return false;
    }
  }

  /// Why the new listener did not answer, in his words, with the SDK's own
  /// code kept at the end so a report back can name it.
  String _whyNot(Object error) {
    if (error is! TajweedUnavailable) {
      return 'المستمع الجديد ما ردّش. سمعت الجولة دي بالمستمع القديم.';
    }
    final what = switch (error.code) {
      'needs_connection' => 'محتاج نت مرة واحدة عشان يفتح',
      'reference_missing' => 'بيانات الآيات مش على التليفون',
      'runtime_unsupported' => 'التليفون ده مش مدعوم',
      'invalid_key' || 'server_rejected' => 'المفتاح مرفوض من Quran Lab',
      'storage_full' => 'الذاكرة مليانة',
      'microphone_denied' => 'إذن الميكروفون مقفول',
      'not_ready' => 'النموذج لسه مفتوحش',
      'session_open' => 'جولة قبلها لسه مفتوحة',
      _ => error.message,
    };
    final where = error.step == 'units'
        ? ' (بيانات الآية)'
        : error.step == 'recognize'
            ? ' (السماع)'
            : '';
    return 'المستمع الجديد ما ردّش: $what$where [${error.code}]. '
        'سمعت الجولة دي بالمستمع القديم.';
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
      engine: _engine,
      revealed: _revealed,
      currentAyah: _current,
      match: _match,
      onRestart: _restart,
      onNext: _tajweed ? null : _next,
      note: _note,
      recording: _mic.isRecording,
      busy: _busy,
      onStart: _start,
      onStop: _stop,
      onDownload: _download,
      onRetry: _download,
      tajweed: _tajweed,
    );
  }
}
