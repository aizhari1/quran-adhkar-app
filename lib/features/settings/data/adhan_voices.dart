import 'package:shared_preferences/shared_preferences.dart';

/// One recorded adhan.
///
/// Every voice here is a file bundled inside the app under assets/adhan, so
/// nothing is fetched from the network: not the preview, not the adhan that
/// plays at prayer time. Where a recording came from is recorded in `note`
/// only when it is actually known.
class AdhanVoice {
  const AdhanVoice({
    required this.id,
    required this.name,
    required this.note,
    required this.url,
  });

  final String id;
  final String name;

  /// Where the recording is from, as the source describes it. Left empty when
  /// the source does not say, rather than guessed.
  final String note;
  final String url;
}

/// Bundled recordings, shipped inside the APK so the adhan plays with no
/// network at all. `asset:` is the scheme the alarm service understands; the
/// rest of the path is the Flutter asset, so the copy the picker previews is
/// the same copy that plays at prayer time.
const String _adhanAssetDir = 'assets/adhan/';

const List<AdhanVoice> adhanVoices = [
  AdhanVoice(
      id: 'makkah',
      name: 'الحرم المكي',
      note: 'أذان الحرم',
      url: 'asset:${_adhanAssetDir}adhan_makkah.mp3'),
  AdhanVoice(
      id: 'madinah',
      name: 'الحرم المدني',
      note: 'أذان الحرم',
      url: 'asset:${_adhanAssetDir}adhan_madinah.mp3'),
  AdhanVoice(
      id: 'aqsa',
      name: 'المسجد الأقصى',
      note: 'أذان المسجد الأقصى',
      url: 'asset:${_adhanAssetDir}adhan_aqsa.mp3'),
  AdhanVoice(
      id: 'afasy',
      name: 'مشاري العفاسي',
      note: 'تسجيل آخر',
      url: 'asset:${_adhanAssetDir}adhan_afasy.mp3'),
  AdhanVoice(
      id: 'qatami',
      name: 'ناصر القطامي',
      note: '',
      url: 'asset:${_adhanAssetDir}adhan_qatami.mp3'),
  AdhanVoice(
      id: 'abdulbasit',
      name: 'عبدالباسط عبدالصمد',
      note: 'أذان القاهرة',
      url: 'asset:${_adhanAssetDir}adhan_abdulbasit.mp3'),
  AdhanVoice(
      id: 'hussary',
      name: 'محمود خليل الحصري',
      note: 'أذان القاهرة',
      url: 'asset:${_adhanAssetDir}adhan_hussary.mp3'),
];

/// Fajr carries «الصلاة خير من النوم», so it has its own recordings.
const List<AdhanVoice> fajrVoices = [
  AdhanVoice(id: 'same', name: 'نفس صوت الأذان', note: '', url: ''),
  AdhanVoice(
      id: 'fajr_makkah',
      name: 'أذان الفجر — الحرم المكي',
      note: '',
      url: 'asset:${_adhanAssetDir}adhan_fajr_makkah.mp3'),
  AdhanVoice(
      id: 'fajr_madinah',
      name: 'أذان الفجر — الحرم المدني',
      note: '',
      url: 'asset:${_adhanAssetDir}adhan_fajr_madinah.mp3'),
  AdhanVoice(
      id: 'fajr_cairo',
      name: 'أذان الفجر — القاهرة',
      note: '',
      url: 'asset:${_adhanAssetDir}adhan_fajr_cairo.mp3'),
];

/// The five prayers the sound can be turned on for, in the order they occur.
const List<List<String>> adhanPrayers = [
  ['fajr', 'الفجر'],
  ['dhuhr', 'الظهر'],
  ['asr', 'العصر'],
  ['maghrib', 'المغرب'],
  ['isha', 'العشاء'],
];

AdhanVoice voiceById(String? id) => adhanVoices.firstWhere(
      (v) => v.id == id,
      orElse: () => adhanVoices.first,
    );

AdhanVoice fajrVoiceById(String? id) => fajrVoices.firstWhere(
      (v) => v.id == id,
      orElse: () => fajrVoices.first,
    );

/// What actually plays at a given prayer: the Fajr recording when one was
/// chosen for Fajr, the prayer voice otherwise.
String adhanUrlFor(String prayer, String voiceId, String fajrId) {
  if (prayer == 'fajr') {
    final fajr = fajrVoiceById(fajrId);
    if (fajr.url.isNotEmpty) return fajr.url;
  }
  return voiceById(voiceId).url;
}

class AdhanPrefs {
  static const _voice = 'adhan_voice';
  static const _fajr = 'adhan_fajr';
  static const _master = 'adhan_sound_on';
  static const _voiceUrl = 'adhan_voice_url';
  static const _fajrUrl = 'adhan_fajr_url';
  static String _prayerKey(String p) => 'adhan_on_$p';

  static Future<({String voice, String fajr, bool master})> read() async {
    final p = await SharedPreferences.getInstance();
    // An id saved by an older build may not exist any more (the voices used to
    // be network URLs). Falling back to the default keeps the picker honest,
    // and the URLs are then rewritten below so the alarm service stops holding
    // a stale remote link.
    var voice = p.getString(_voice) ?? adhanVoices.first.id;
    if (!adhanVoices.any((v) => v.id == voice)) voice = adhanVoices.first.id;
    var fajr = p.getString(_fajr) ?? fajrVoices.first.id;
    if (!fajrVoices.any((v) => v.id == fajr)) fajr = fajrVoices.first.id;
    // The alarm service reads the URLs, not the ids, and it can run before
    // this screen was ever opened, so they are written the first time the
    // settings are read as well as on every change.
    final wantedVoiceUrl = voiceById(voice).url;
    final wantedFajrUrl = fajrVoiceById(fajr).url;
    final fajrUrl = wantedFajrUrl.isEmpty ? wantedVoiceUrl : wantedFajrUrl;
    if (p.getString(_voiceUrl) != wantedVoiceUrl) {
      await p.setString(_voiceUrl, wantedVoiceUrl);
    }
    if (p.getString(_fajrUrl) != fajrUrl) {
      await p.setString(_fajrUrl, fajrUrl);
    }
    if (p.getString(_voice) != voice) await p.setString(_voice, voice);
    // The alarm service runs before any Flutter screen and only reads strings,
    // so the reciter's name is written alongside the id for it to print.
    final voiceName = voiceById(voice).name;
    if (p.getString('adhan_voice_name') != voiceName) {
      await p.setString('adhan_voice_name', voiceName);
    }
    if (p.getString(_fajr) != fajr) await p.setString(_fajr, fajr);
    return (
      voice: voice,
      fajr: fajr,
      // The adhan is on unless he turns it off: a fresh install should call
      // the prayer, not sit silent with every row apologising for itself.
      master: p.getBool(_master) ?? true,
    );
  }

  /// The chosen id, and the URL behind it. The alarm service runs outside
  /// Flutter and cannot resolve an id, so the URL is stored with it.
  static Future<void> setVoice(String id) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_voice, id);
    await p.setString(_voiceUrl, voiceById(id).url);
    await _storeFajrUrl();
  }

  static Future<void> setFajr(String id) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_fajr, id);
    await _storeFajrUrl();
  }

  static Future<void> _storeFajrUrl() async {
    final p = await SharedPreferences.getInstance();
    final voice = voiceById(p.getString(_voice)).url;
    final fajr = fajrVoiceById(p.getString(_fajr)).url;
    await p.setString(_fajrUrl, fajr.isEmpty ? voice : fajr);
  }
  static Future<void> setMaster(bool on) async =>
      (await SharedPreferences.getInstance()).setBool(_master, on);

  static Future<bool> prayerOn(String prayer) async =>
      (await SharedPreferences.getInstance()).getBool(_prayerKey(prayer)) ??
      true;
  static Future<void> setPrayer(String prayer, bool on) async =>
      (await SharedPreferences.getInstance()).setBool(_prayerKey(prayer), on);
}
