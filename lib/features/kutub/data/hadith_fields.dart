/// The three things a reader asks of a narration: its number, who narrated it,
/// and what is said of its grade.
///
/// The bundled Kutub Sitta carry two fields per narration, the collection's
/// number and the text, and nothing else. So:
///
///  * the number is the source's own, read straight from the data;
///  * the narrator is read out of the isnad that opens the text, and is only
///    ever labelled as the last narrator the isnad names, because that is what
///    it is — the app did not weigh the chain;
///  * the grade is only ever the sentence the book itself states, quoted, and
///    is absent for the books that state none. Where it is absent the reader is
///    sent to الدرر السنية, which grades, rather than being handed a label this
///    app invented.
library;

/// Marks that carry no letter: harakat, Quranic annotation signs, the dagger
/// alif, tatweel, and the bidi marks the source wraps some words in.
bool _isMark(int c) {
  if (c >= 0x0610 && c <= 0x061A) return true;
  if (c >= 0x064B && c <= 0x065F) return true;
  if (c == 0x0670 || c == 0x0640) return true;
  if (c >= 0x06D6 && c <= 0x06ED) return true;
  if (c == 0x200E || c == 0x200F || c == 0x061C) return true;
  return false;
}

/// The text without its marks, so a name can be compared as it is written.
String bareHadithText(String text) {
  final out = StringBuffer();
  for (final c in text.runes) {
    if (!_isMark(c)) out.writeCharCode(c);
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Where the source names the Prophet: everything before this is the isnad.
const List<String> _prophetMarkers = [
  'رسول الله',
  'النبي',
  'صلى الله عليه وسلم',
];

const List<String> _nameOpeners = [
  'أبي', 'ابي', 'أبو', 'ابو', 'عبد', 'ابن', 'أم', 'ام', 'عمر', 'علي',
  'عائشة', 'أنس', 'انس', 'جابر', 'سلمة', 'حمزة', 'خالد', 'سعد', 'أسماء',
  'اسماء', 'زيد', 'بلال', 'عثمان', 'طلحة', 'الزبير', 'معاذ', 'حذيفة',
  'ثوبان', 'عمرو', 'عمران', 'أوس', 'شداد', 'كعب', 'نعيم', 'عقبة', 'البراء',
  'سمرة', 'المقداد', 'صفية', 'زينب', 'ميمونة', 'حفصة', 'جويرية', 'أبوهريرة',
];

/// A single word that is still a person: عائشة، أنس، عمر and their like. A
/// two-word fragment is only accepted when it opens with one of these names.
const Set<String> _singleWordNames = {
  'عائشة', 'أنس', 'عمر', 'علي', 'جابر', 'سلمة', 'حمزة', 'خالد', 'سعد',
  'أسماء', 'زيد', 'بلال', 'عثمان', 'طلحة', 'الزبير', 'معاذ', 'حذيفة',
  'ثوبان', 'عمرو', 'عمران', 'أوس', 'شداد', 'كعب', 'نعيم', 'عقبة', 'البراء',
  'سمرة', 'المقداد', 'صفية', 'زينب', 'ميمونة', 'حفصة', 'جويرية',
};

final RegExp _aboutName = RegExp(
    '(?:عن|سمعت|حدثني|أخبرني)\\s+([^،:.«»"]{3,45}?)\\s*'
    '(?=،|:|قال|رضي|رضى|عن|\$)');
final RegExp _lettersOnly = RegExp(r'^[\u0621-\u064A ]+$');
final RegExp _trailingPraise = RegExp(
    r'\s*((رضي|رضى) الله (عنه|عنها|عنهم|عنهن)?|رحمه الله)\s*$');

/// The last narrator the isnad names before the Prophet.
///
/// This is a reading of the chain, not a judgement of it: it is the person the
/// source's own sentence puts closest to «قال رسول الله». It is returned with
/// no title and no rank, and it is null when the chain does not give a name
/// that can be read as one.
String? narratorOf(String text) {
  final bare = bareHadithText(text);
  if (bare.isEmpty) return null;
  var cut = -1;
  for (final marker in _prophetMarkers) {
    final at = bare.indexOf(marker);
    if (at > 10 && (cut < 0 || at < cut)) cut = at;
  }
  final head = bare.substring(0, cut > 0 ? cut : (bare.length < 500 ? bare.length : 500));
  final matches = _aboutName.allMatches(head).toList();
  for (final match in matches.reversed) {
    var name = match.group(1)!.trim().replaceAll(_trailingPraise, '').trim();
    name = name.replaceAll(RegExp(r'^[،:. ]+|[،:. ]+$'), '');
    if (!_lettersOnly.hasMatch(name)) continue;
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty || words.length > 6) continue;
    final opens = _nameOpeners.any((o) => name.startsWith(o));
    if (words.length == 1 && !_singleWordNames.contains(name)) continue;
    if (!opens) continue;
    return name;
  }
  return null;
}

/// The grade the book itself states, as the book states it.
///
/// Only جامع الترمذي (and rarely السنن) ends a narration with its own verdict,
/// and only that sentence is ever shown. Nothing here decides a grade.
final RegExp _verdict = RegExp(
  r'(?:هذا\s+)?حديث\s+(حسن\s+صحيح\s+غريب|حسن\s+صحيح|حسن\s+غريب|صحيح\s+غريب'
  r'|حسن\s+جيد|حسن|صحيح|ضعيف|منكر|غريب|موضوع|جيد)',
);

String? gradeOf(String text) {
  final bare = bareHadithText(text);
  if (bare.length < 40) return null;
  final from = (bare.length * 0.7).floor();
  final tail = bare.substring(from);
  final match = _verdict.firstMatch(tail);
  if (match == null) return null;
  return match.group(0)!.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// The words to hand الدرر السنية so it can find this narration: the opening of
/// the matn, where the meaning is, rather than the isnad, where the names are.
String dorarQueryOf(String text) {
  var bare = bareHadithText(text);
  var start = 0;
  for (final marker in _prophetMarkers) {
    final at = bare.lastIndexOf(marker);
    if (at > 0) {
      final after = at + marker.length;
      if (after > start) start = after;
    }
  }
  bare = bare.substring(start);
  bare = bare.replaceFirst(RegExp(r'^[\s،:.«»"]+'), '');
  bare = bare.replaceFirst(RegExp(r'^(قال|يقول|أن|أنه|عن|قالوا)\s+'), '');
  bare = bare.replaceFirst(RegExp(r'^[\s،:.«»"]+'), '');
  final words = bare.split(' ').where((w) => w.isNotEmpty).take(8).join(' ');
  bare = words;
  if (words.trim().isEmpty) {
    return bareHadithText(text).split(' ').take(8).join(' ');
  }
  return words;
}

/// The الدرر السنية search for one narration. Opened in the browser: their
/// encyclopedia answers with its own grading, which is the only grading this
/// app is willing to put next to a hadith.
Uri dorarSearchUri(String query) =>
    Uri.https('dorar.net', '/hadith/search', {'q': query});

/// Every name the chain names, in the order the chain has them, with where it
/// sits in the original text so a reader can put his finger on it.
///
/// The same reading as [narratorOf] — the words a transmission verb introduces
/// — but all of them and with their places kept, because a chain is a list of
/// men and each one has an entry in تقريب التهذيب worth opening. The positions
/// are read through the same mark-stripping the name reading uses, so a span is
/// exactly the letters under the finger, harakat and all.
final RegExp _chainVerb = RegExp(
    '(?:حدثنا|حدثني|أخبرنا|أخبرني|سمعت|عن)\\s+([^،:.]{3,45}?)\\s*(?=،|:|قال|رضي|رضى|عن|\$)');

List<({String name, int start, int end})> chainNarrators(String text) {
  if (text.isEmpty) return const [];
  // The bare text, and where each of its letters came from.
  final bare = StringBuffer();
  final map = <int>[];
  for (var i = 0; i < text.length; i++) {
    final c = text.codeUnitAt(i);
    if (_isMark(c)) continue;
    bare.writeCharCode(c);
    map.add(i);
  }
  final bareText = bare.toString();
  var cut = bareText.length;
  for (final marker in _prophetMarkers) {
    final at = bareText.indexOf(marker);
    if (at > 10 && at < cut) cut = at;
  }
  final head = bareText.substring(0, cut);
  final out = <({String name, int start, int end})>[];
  for (final match in _chainVerb.allMatches(head)) {
    final group = match.group(1)!;
    final trimmed = group.trim();
    var name = trimmed.replaceAll(_trailingPraise, '').trim();
    name = name.replaceAll(RegExp(r'^[،:. ]+|[،:. ]+$'), '').trim();
    if (name.isEmpty) continue;
    if (!_lettersOnly.hasMatch(name)) continue;
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty || words.length > 6) continue;
    final lead = group.length - group.trimLeft().length;
    final fromBare = match.start + match.group(0)!.indexOf(group) + lead;
    final toBare = fromBare + name.length - 1;
    if (fromBare < 0 || toBare >= map.length) continue;
    final start = map[fromBare];
    final end = map[toBare] + 1;
    // The name as the page prints it, not as it was read: the reader taps the
    // letters he can see, harakat and all.
    out.add((name: text.substring(start, end), start: start, end: end));
  }
  return out;
}
