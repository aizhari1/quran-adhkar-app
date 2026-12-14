import 'dart:convert';

import 'package:http/http.dart' as http;

/// One reciter the app can play. The Egyptian voices come first because that is
/// the order he asked for; the rest follow.
class Reciter {
  const Reciter(this.id, this.name, this.style, {this.egyptian = false});

  final int id;
  final String name;
  final String style;
  final bool egyptian;
}

const reciters = <Reciter>[
  Reciter(2, 'عبد الباسط عبد الصمد', 'مرتل', egyptian: true),
  Reciter(1, 'عبد الباسط عبد الصمد', 'مجوّد', egyptian: true),
  Reciter(9, 'محمد صديق المنشاوي', 'مرتل', egyptian: true),
  Reciter(8, 'محمد صديق المنشاوي', 'مجوّد', egyptian: true),
  Reciter(6, 'محمود خليل الحصري', 'مرتل', egyptian: true),
  Reciter(12, 'محمود خليل الحصري', 'المعلّم', egyptian: true),
  Reciter(11, 'محمد محمود الطبلاوي', 'مرتل', egyptian: true),
  Reciter(3, 'عبد الرحمن السديس', 'مرتل'),
  Reciter(4, 'أبو بكر الشاطري', 'مرتل'),
  Reciter(7, 'مشاري العفاسي', 'مرتل'),
  Reciter(5, 'هاني الرفاعي', 'مرتل'),
  Reciter(10, 'سعود الشريم', 'مرتل'),
];

/// Where an ayah's audio lives. The API answers with a path on their CDN; the
/// app streams it and never keeps a copy, which is what their terms allow.
class RecitationRepository {
  RecitationRepository({http.Client? client}) : _client = client;

  final http.Client? _client;

  Future<http.Response> _get(Uri uri) => _client?.get(uri) ?? http.get(uri);
  static const _base = 'https://api.quran.com/api/v4/recitations';
  static const _cdn = 'https://verses.quran.com/';

  /// Fetch the page's clips, then order them by the reader dataset's ayah
  /// keys. Missing clips fail the page instead of silently skipping an ayah.
  Future<List<Uri>> urlsForPage(
    int reciterId,
    int page,
    List<String> verseKeys,
  ) async {
    if (verseKeys.isEmpty) throw StateError('Page has no verses');
    final clips = <String, Uri>{};
    for (var batch = 1; batch <= 20; batch++) {
      final endpoint = Uri.parse('$_base/$reciterId/by_page/$page')
          .replace(queryParameters: {'page': '$batch'});
      final response =
          await _get(endpoint).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw StateError('Recitation unavailable');
      }
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      for (final file in body['audio_files'] as List<dynamic>) {
        final key = file['verse_key'] as String;
        final path = file['url'] as String;
        final uri = Uri.parse(_cdn).resolve(path);
        if (uri.scheme == 'https' && uri.host == Uri.parse(_cdn).host) {
          clips[key] = uri;
        }
      }
      if (verseKeys.every(clips.containsKey)) {
        return [for (final key in verseKeys) clips[key]!];
      }
      final next = body['pagination']?['next_page'];
      if (next != batch + 1) break;
    }
    throw StateError('Page recitation is incomplete');
  }

  Future<String?> urlFor(int reciterId, int surah, int ayah) async {
    try {
      final response = await http
          .get(Uri.parse('$_base/$reciterId/by_ayah/$surah:$ayah'))
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final files = body['audio_files'] as List<dynamic>?;
      if (files == null || files.isEmpty) return null;
      final path = (files.first as Map<String, dynamic>)['url'] as String?;
      if (path == null) return null;
      return path.startsWith('http') ? path : '$_cdn$path';
    } catch (_) {
      return null;
    }
  }
}
