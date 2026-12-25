import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// What the scholars said about a hadith, as the shipped data records it.
///
/// The app's Arabic books come from fawazahmed0/hadith-api, and the same
/// repository's English editions carry a `grades` list per hadith with the same
/// numbering. The table here is built from those, so a grade is never inferred:
/// if the data has no grade for a hadith, there is no grade to show.
///
/// Coverage is Abu Dawud, Tirmidhi, Nasa'i and Ibn Majah. Bukhari and Muslim
/// carry no per-hadith grade in that data at all, and nothing here invents one
/// for them.
class HadithGrading {
  HadithGrading._(this._books, this._scholars, this._grades);

  final Map<String, Map<String, List<List<int>>>> _books;
  final List<String> _scholars;
  final List<String> _grades;

  static HadithGrading? _cache;

  static Future<HadithGrading> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/hadith/grading.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final books = <String, Map<String, List<List<int>>>>{};
    (data['books'] as Map<String, dynamic>).forEach((book, rows) {
      final out = <String, List<List<int>>>{};
      (rows as Map<String, dynamic>).forEach((number, pairs) {
        out[number] = [
          for (final pair in pairs as List)
            [for (final i in pair as List) (i as num).toInt()],
        ];
      });
      books[book] = out;
    });
    final grading = HadithGrading._(
      books,
      [for (final s in data['scholars'] as List) s as String],
      [for (final g in data['grades'] as List) g as String],
    );
    _cache = grading;
    return grading;
  }

  /// Every scholar's opinion on one hadith, in the order the data records it.
  /// Empty when the book or the hadith carries no grade.
  List<({String scholar, String grade})> forHadith(String book, int number) {
    final pairs = _books[book]?['$number'];
    if (pairs == null) return const [];
    return [
      for (final pair in pairs)
        if (pair.length == 2 && pair[0] < _scholars.length &&
            pair[1] < _grades.length)
          (scholar: _scholars[pair[0]], grade: _grades[pair[1]]),
    ];
  }

  /// Whether this book has per-hadith grades in the shipped data at all.
  bool covers(String book) => _books.containsKey(book);
}

/// The grade strings are the source's transliteration of standard Arabic terms.
/// This maps them back, term by term, so the reader sees «صحيح لغيره» rather
/// than `Sahih Lighairihi`. It renames nothing: a grade the data does not carry
/// still has no entry here and passes through unchanged.
const _gradeTerms = <String, String>{
  'Agreed Upon': 'متفق عليه',
  'Lighairihi': 'لغيره',
  'Mutawatir': 'متواتر',
  'Isnaad': 'إسناد',
  'Sanad': 'سند',
  'Mawdu': 'موضوع',
  'Munkar': 'منكر',
  'Muquf': 'موقوف',
  'Mauquf': 'موقوف',
  'Maqtu': 'مقطوع',
  'Mursal': 'مرسل',
  'Hadith': 'حديث',
  'Matn': 'متن',
  'Batil': 'باطل',
  'Shadh': 'شاذ',
  'Sahih': 'صحيح',
  'Daif': 'ضعيف',
  'Hasan': 'حسن',
  'Very': 'شديد',
  'Muslim': 'مسلم',
  'Bukhari': 'البخاري',
};

const _scholarsAr = <String, String>{
  'Al-Albani': 'الألباني',
  'Muhammad Muhyi Al-Din Abdul Hamid': 'محمد محيي الدين عبد الحميد',
  'Shuaib Al Arnaut': 'شعيب الأرناؤوط',
  'Zubair Ali Zai': 'زبير علي زئي',
  'Ahmad Muhammad Shakir': 'أحمد محمد شاكر',
  'Bashar Awad Maarouf': 'بشار عواد معروف',
  'Abu Ghuddah': 'أبو غدة',
  'Muhammad Fouad Abd al-Baqi': 'محمد فؤاد عبد الباقي',
};

String _arabicDigitsOf(String text) => text.replaceAllMapped(
    RegExp('[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

String arabicGrade(String grade) {
  if (grade.trim() == '-' || grade.trim().isEmpty) return '—';
  var out = grade;
  for (final entry in _gradeTerms.entries) {
    out = out.replaceAll(RegExp('\\b${entry.key}\\b'), entry.value);
  }
  return _arabicDigitsOf(out);
}

String arabicScholar(String scholar) => _scholarsAr[scholar] ?? scholar;
