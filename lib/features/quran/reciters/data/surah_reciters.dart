/// The four recitations he asked for, each as a full mushaf of surah files.
///
/// The files are MP3Quran's own, streamed from their CDN over https, one file
/// per surah: nothing is copied into the app and nothing is downloaded unless a
/// surah is kept. Every address below was answered for all 114 surahs.
class SurahReciter {
  const SurahReciter({
    required this.id,
    required this.name,
    required this.style,
    required this.server,
  });

  final String id;
  final String name;
  final String style;

  /// The directory that holds `001.mp3` … `114.mp3`.
  final String server;

  Uri surah(int number) =>
      Uri.parse('$server${number.toString().padLeft(3, '0')}.mp3');
}

const List<SurahReciter> kSurahReciters = [
  SurahReciter(
    id: 'minshawi',
    name: 'محمد صديق المنشاوي',
    style: 'مرتل',
    server: 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r1/',
  ),
  SurahReciter(
    id: 'husary',
    name: 'محمود خليل الحصري',
    style: 'مرتل',
    server: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r1/',
  ),
  SurahReciter(
    id: 'banna',
    name: 'محمود علي البنا',
    style: 'مرتل',
    server: 'https://cdn.mp3quran.net/audio/mahmoud-banna/r1/',
  ),
  SurahReciter(
    id: 'abdulbasit',
    name: 'عبد الباسط عبد الصمد',
    style: 'مرتل',
    server: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r3/',
  ),
];

SurahReciter? surahReciterById(String id) {
  for (final r in kSurahReciters) {
    if (r.id == id) return r;
  }
  return null;
}
