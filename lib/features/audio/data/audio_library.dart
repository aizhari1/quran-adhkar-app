import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../quran/data/surah_metadata.dart';

/// The audio library: the reciters, what is saved on the phone, and the one
/// player the app plays through.
///
/// Nothing is bundled. The catalogue comes from mp3quran's public reciter list
/// — one file per surah, 001.mp3 … 114.mp3 under each edition's server — and a
/// surah is saved to the phone only when the reader asks for it, then played
/// from the file with no network at all.
///
/// Ayah-level playback is not offered here on purpose: these editions are one
/// file per surah, and there is no timing data for them, so an ayah band would
/// be a guess drawn over the audio. The app's other player — the one on the
/// printed mushaf page — plays per-ayah clips for the reciters that have them.
class AudioEdition {
  const AudioEdition({
    required this.id,
    required this.name,
    required this.server,
    required this.surahs,
  });

  final int id;
  final String name;
  final String server;
  final List<int> surahs;

  /// «حفص عن عاصم - مرتل» → «مرتل», which is what the card's chip says.
  String get style {
    final at = name.lastIndexOf('-');
    final tail = at < 0 ? name : name.substring(at + 1);
    return tail.trim();
  }

  /// The file for a surah, or null when this edition does not carry it.
  ///
  /// The check is not paranoia: mp3quran's CDN answers a missing file with a
  /// 302 to *another reciter's* file rather than a 404 (asking for a surah
  /// محمد رفعت does not have returns المنشاوي's recording, with 200). Building
  /// the URL without this test would play the wrong man under the right name.
  Uri? urlFor(int surah) {
    if (!surahs.contains(surah)) return null;
    return Uri.parse('$server${surah.toString().padLeft(3, '0')}.mp3');
  }

  /// Whether this edition carries a surah at all.
  bool has(int surah) => surahs.contains(surah);
}

class AudioReciter {
  const AudioReciter({required this.id, required this.name, required this.editions});

  final int id;
  final String name;
  final List<AudioEdition> editions;

  bool get isEgyptianRadio => isEgyptianRadioName(name);

  bool get isMajor => isMajorReaderName(name);

  /// The first edition that is a murattal, else the first there is.
  AudioEdition get primary => editions.firstWhere(
        (e) => e.style.contains('مرتل'),
        orElse: () => editions.first,
      );
}

/// The readers of the Egyptian Radio generation, by the exact name the source
/// spells them with.
///
/// This is a list of names, not a substring test: matching on fragments put
/// «ياسر سلامة» in the radio generation because his name ends in «سلامة».
/// Names the source does not carry today are not listed — a category is what it
/// says it is or it is not shown.
const Set<String> egyptianRadioNames = {
  'محمد رفعت',
  'عبدالباسط عبدالصمد',
  'محمود خليل الحصري',
  'محمد صديق المنشاوي',
  'مصطفى إسماعيل',
  'محمود علي البنا',
  'محمد الطبلاوي',
  'أحمد نعينع',
  'محمود عبدالحكم',
  'أحمد الطرابلسي',
  'العشري عمران',
};

/// The major voices: the radio generation above plus the readers the app
/// treats as its main contemporary voices. Every name here is one the source
/// returns today.
const Set<String> majorReaderNames = {
  ...egyptianRadioNames,
  'عبدالرحمن السديس',
  'سعود الشريم',
  'علي بن عبدالرحمن الحذيفي',
  'ماهر المعيقلي',
  'مشاري العفاسي',
  'سعد الغامدي',
  'شيخ أبو بكر الشاطري',
  'محمد أيوب',
  'عبدالله عواد الجهني',
  'عبدالله بصفر',
  'ياسر الدوسري',
  'خالد الجليل',
};

/// A name reduced to what identifies it: no spaces, no tatweel, no harakat, and
/// one spelling of alef, ya and ta-marbuta.
///
/// The source writes «عبدالرحمن السديس»; a reader — and the list this file was
/// written from — writes «عبد الرحمن السديس». They are the same man, and a
/// category that turns on one space inside a third party's data is a category
/// that can empty itself overnight.
String nameKey(String name) {
  final buffer = StringBuffer();
  for (final rune in name.trim().runes) {
    if (rune == 0x20 || rune == 0x0640) continue; // space, tatweel
    if (rune >= 0x064B && rune <= 0x0652) continue; // harakat
    final ch = String.fromCharCode(rune);
    if (ch == 'أ' || ch == 'إ' || ch == 'آ' || ch == 'ٱ') {
      buffer.write('ا');
    } else if (ch == 'ى') {
      buffer.write('ي');
    } else if (ch == 'ة') {
      buffer.write('ه');
    } else {
      buffer.write(ch);
    }
  }
  return buffer.toString();
}

final Set<String> _radioKeys = {for (final n in egyptianRadioNames) nameKey(n)};
final Set<String> _majorKeys = {for (final n in majorReaderNames) nameKey(n)};

bool isEgyptianRadioName(String name) => _radioKeys.contains(nameKey(name));
bool isMajorReaderName(String name) => _majorKeys.contains(nameKey(name));

const String kRecitersUrl = 'https://mp3quran.net/api/v3/reciters?language=ar';

/// Parses the reciter list. Kept apart from the network call so a test can feed
/// it a saved answer.
List<AudioReciter> parseReciters(String raw) {
  final json = jsonDecode(raw) as Map<String, dynamic>;
  final out = <AudioReciter>[];
  for (final item in (json['reciters'] as List<dynamic>? ?? const [])) {
    final map = (item as Map).cast<String, dynamic>();
    final editions = <AudioEdition>[];
    for (final m in (map['moshaf'] as List<dynamic>? ?? const [])) {
      final moshaf = (m as Map).cast<String, dynamic>();
      final server = (moshaf['server'] as String? ?? '').trim();
      if (server.isEmpty) continue;
      final list = (moshaf['surah_list'] as String? ?? '')
          .split(',')
          .map((s) => int.tryParse(s.trim()))
          .whereType<int>()
          .toList();
      editions.add(AudioEdition(
        id: (moshaf['id'] as num?)?.toInt() ?? 0,
        name: moshaf['name'] as String? ?? '',
        server: server.endsWith('/') ? server : '$server/',
        surahs: list.isEmpty
            ? [for (var i = 1; i <= 114; i++) i]
            : list,
      ));
    }
    if (editions.isEmpty) continue;
    out.add(AudioReciter(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: (map['name'] as String? ?? '').trim(),
      editions: editions,
    ));
  }
  out.sort((a, b) {
    if (a.isMajor != b.isMajor) return a.isMajor ? -1 : 1;
    return a.name.compareTo(b.name);
  });
  return out;
}

final audioCatalogueProvider = FutureProvider<List<AudioReciter>>((ref) async {
  final response = await http
      .get(Uri.parse(kRecitersUrl))
      .timeout(const Duration(seconds: 20));
  if (response.statusCode != 200) {
    throw StateError('قائمة القراء مش متاحة دلوقتي');
  }
  return parseReciters(utf8.decode(response.bodyBytes));
});

/// One surah saved on the phone.
class SavedSurah {
  const SavedSurah({
    required this.reciterId,
    required this.reciterName,
    required this.editionId,
    required this.editionName,
    required this.surah,
    required this.bytes,
    required this.savedAt,
  });

  final int reciterId;
  final String reciterName;
  final int editionId;
  final String editionName;
  final int surah;
  final int bytes;
  final DateTime savedAt;

  String get key => '$reciterId:$editionId:$surah';

  Map<String, dynamic> toJson() => {
        'reciterId': reciterId,
        'reciterName': reciterName,
        'editionId': editionId,
        'editionName': editionName,
        'surah': surah,
        'bytes': bytes,
        'savedAt': savedAt.toIso8601String(),
      };

  static SavedSurah fromJson(Map<String, dynamic> json) => SavedSurah(
        reciterId: (json['reciterId'] as num).toInt(),
        reciterName: json['reciterName'] as String? ?? '',
        editionId: (json['editionId'] as num).toInt(),
        editionName: json['editionName'] as String? ?? '',
        surah: (json['surah'] as num).toInt(),
        bytes: (json['bytes'] as num?)?.toInt() ?? 0,
        savedAt: DateTime.tryParse(json['savedAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );
}

/// What is on the phone, and the download that puts it there.
///
/// The manifest is a small JSON file beside the audio: a file whose entry is
/// missing is treated as not saved, so a half-finished download never shows up
/// as a saved surah.
class AudioStore {
  AudioStore._(this._dir, this._saved);

  final Directory _dir;
  final Map<String, SavedSurah> _saved;

  static AudioStore? _cache;

  static Future<AudioStore> open() async {
    final cached = _cache;
    if (cached != null) return cached;
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/audio');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final manifest = File('${dir.path}/manifest.json');
    final saved = <String, SavedSurah>{};
    if (manifest.existsSync()) {
      try {
        final json = jsonDecode(manifest.readAsStringSync()) as Map<String, dynamic>;
        for (final entry in (json['saved'] as List<dynamic>? ?? const [])) {
          final item = SavedSurah.fromJson((entry as Map).cast<String, dynamic>());
          saved[item.key] = item;
        }
      } catch (_) {
        // A manifest we cannot read is no worse than none: the files on disk
        // are re-checked when a surah is asked for.
      }
    }
    final store = AudioStore._(dir, saved);
    _cache = store;
    return store;
  }

  List<SavedSurah> get all {
    final list = _saved.values.toList()
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return list;
  }

  int get totalBytes =>
      _saved.values.fold(0, (sum, item) => sum + item.bytes);

  SavedSurah? find(int reciterId, int editionId, int surah) =>
      _saved['$reciterId:$editionId:$surah'];

  File fileFor(SavedSurah item) => File(
      '${_dir.path}/${item.reciterId}_${item.editionId}_${item.surah}.mp3');

  Future<void> _writeManifest() async {
    final manifest = File('${_dir.path}/manifest.json');
    await manifest.writeAsString(jsonEncode({
      'saved': [for (final item in _saved.values) item.toJson()],
    }));
  }

  Future<void> delete(SavedSurah item) async {
    final file = fileFor(item);
    if (file.existsSync()) file.deleteSync();
    _saved.remove(item.key);
    await _writeManifest();
  }

  /// Downloads one surah and records it. [onProgress] gets bytes so far and the
  /// total the server stated, which is 0 when it states none.
  Future<SavedSurah> download({
    required AudioReciter reciter,
    required AudioEdition edition,
    required int surah,
    void Function(int received, int total)? onProgress,
  }) async {
    final key = '${reciter.id}:${edition.id}:$surah';
    final target = File('${_dir.path}/${reciter.id}_${edition.id}_$surah.mp3');
    final part = File('${target.path}.part');
    final client = http.Client();
    try {
      final url = edition.urlFor(surah);
      if (url == null) {
        throw StateError('القارئ ده مش عنده السورة دي');
      }
      final request = http.Request('GET', url);
      final response = await client.send(request);
      if (response.statusCode != 200) {
        throw StateError('السورة مش متاحة للتحميل');
      }
      final total = response.contentLength ?? 0;
      final sink = part.openWrite();
      var received = 0;
      await for (final chunk in response.stream) {
        received += chunk.length;
        sink.add(chunk);
        onProgress?.call(received, total);
      }
      await sink.close();
      if (target.existsSync()) target.deleteSync();
      part.renameSync(target.path);
      final item = SavedSurah(
        reciterId: reciter.id,
        reciterName: reciter.name,
        editionId: edition.id,
        editionName: edition.name,
        surah: surah,
        bytes: received,
        savedAt: DateTime.now(),
      );
      _saved[key] = item;
      await _writeManifest();
      return item;
    } finally {
      client.close();
      if (part.existsSync()) part.deleteSync();
    }
  }
}

final audioStoreProvider = FutureProvider<AudioStore>((ref) => AudioStore.open());

/// What the player is on, so every screen that shows it agrees.
class AudioNow {
  const AudioNow({
    required this.reciter,
    required this.edition,
    required this.surah,
    required this.surahs,
    required this.localFile,
    this.playing = false,
    this.notice,
  });

  final AudioReciter reciter;
  final AudioEdition edition;
  final int surah;

  /// The surahs the player steps through, in the order the reciter lists them.
  final List<int> surahs;
  final File? localFile;

  /// Whether the player is running. It rides in the state rather than beside
  /// it so every screen that shows the button agrees on which way it faces.
  final bool playing;

  /// Set when a request could not be played, in words the reader can read. It
  /// is part of the state so the screen shows it instead of going quiet.
  final String? notice;

  bool get offline => localFile != null;

  AudioNow copyWith({bool? playing, String? notice}) => AudioNow(
        reciter: reciter,
        edition: edition,
        surah: surah,
        surahs: surahs,
        localFile: localFile,
        playing: playing ?? this.playing,
        notice: notice ?? this.notice,
      );

  String get surahName {
    for (final meta in allSurahs) {
      if (meta.number == surah) return meta.nameArabic;
    }
    return 'سورة $surah';
  }

  int get index => surahs.indexOf(surah);
  int? get previous => index > 0 ? surahs[index - 1] : null;
  int? get next =>
      index >= 0 && index < surahs.length - 1 ? surahs[index + 1] : null;
}

class AudioPlayback extends StateNotifier<AudioNow?> {
  AudioPlayback(this._store) : super(null);

  final Future<AudioStore> _store;
  final AudioPlayer player = AudioPlayer();

  Future<void> play({
    required AudioReciter reciter,
    required AudioEdition edition,
    required int surah,
  }) async {
    final store = await _store;
    final saved = store.find(reciter.id, edition.id, surah);
    final file = saved == null ? null : store.fileFor(saved);
    final exists = file != null && file.existsSync();
    state = AudioNow(
      reciter: reciter,
      edition: edition,
      surah: surah,
      surahs: edition.surahs,
      localFile: exists ? file : null,
    );
    try {
      if (exists) {
        await player.setFilePath(file.path);
      } else {
        final url = edition.urlFor(surah);
        if (url == null) {
          // A visible refusal: the reader is told the recording is not there
          // instead of hearing somebody else or hearing nothing at all.
          state = state?.copyWith(
            playing: false,
            notice: 'القارئ ده مش عنده السورة دي',
          );
          return;
        }
        await player.setUrl(url.toString());
      }
      await player.play();
      state = state?.copyWith(playing: true);
    } catch (_) {
      state = state?.copyWith(playing: false);
      rethrow;
    }
  }

  Future<void> toggle() async {
    final now = state;
    if (now == null) return;
    if (now.playing) {
      await player.pause();
      state = now.copyWith(playing: false);
    } else {
      await player.play();
      state = now.copyWith(playing: true);
    }
  }

  Future<void> stop() async {
    await player.stop();
    state = null;
  }

  Future<void> step(int surah) async {
    final now = state;
    if (now == null) return;
    await play(reciter: now.reciter, edition: now.edition, surah: surah);
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }
}

final audioPlaybackProvider =
    StateNotifierProvider<AudioPlayback, AudioNow?>((ref) {
  return AudioPlayback(ref.watch(audioStoreProvider.future));
});
