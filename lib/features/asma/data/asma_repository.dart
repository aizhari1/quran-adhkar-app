import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One grader's verdict, exactly as the source carries it.
class AsmaGrade {
  const AsmaGrade({
    required this.grader,
    required this.grade,
    this.graderLatin = '',
    this.gradeLatin = '',
  });

  final String grader;
  final String grade;
  final String graderLatin;
  final String gradeLatin;
}

/// The names as one narration enumerates them, with that narration's own
/// reference and grading. Nothing here is written by the app: the names, the
/// promise, the imam's remarks and the verdicts all come from the source.
class AsmaCollection {
  const AsmaCollection({
    required this.title,
    required this.promise,
    required this.promiseReference,
    required this.promiseGrades,
    required this.enumerationReference,
    required this.enumerationGrades,
    required this.imamsWords,
    required this.names,
  });

  final String title;
  final String promise;
  final String promiseReference;
  final List<AsmaGrade> promiseGrades;
  final String enumerationReference;
  final List<AsmaGrade> enumerationGrades;

  /// Imam at-Tirmidhi's own remarks carried with the two narrations.
  final List<String> imamsWords;

  final List<String> names;

  /// The harshest verdict the source records for the enumeration, so the list
  /// is never shown as if it were agreed sound.
  String get enumerationVerdict {
    if (enumerationGrades.isEmpty) return '';
    final verdicts = enumerationGrades.map((g) => g.grade).toSet();
    return verdicts.length == 1 ? verdicts.first : verdicts.join(' / ');
  }

  String gradesLine(List<AsmaGrade> grades) =>
      grades.map((g) => '${g.grader}: ${g.grade}').join(' · ');
}

AsmaCollection parseAsmaCollection(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  final promise = map['promise'] as Map<String, dynamic>;
  final enumeration = map['enumeration'] as Map<String, dynamic>;

  List<AsmaGrade> grades(dynamic list) => [
        for (final g in (list as List<dynamic>))
          AsmaGrade(
            grader: (g as Map<String, dynamic>)['grader'] as String,
            grade: g['grade'] as String,
            graderLatin: (g['graderLatin'] as String?) ?? '',
            gradeLatin: (g['gradeLatin'] as String?) ?? '',
          ),
      ];

  return AsmaCollection(
    title: map['title'] as String,
    promise: promise['text'] as String,
    promiseReference: promise['reference'] as String,
    promiseGrades: grades(promise['grades']),
    enumerationReference: enumeration['reference'] as String,
    enumerationGrades: grades(enumeration['grades']),
    imamsWords: [
      for (final w in (enumeration['imamsWords'] as List<dynamic>)) w as String,
    ],
    names: [for (final n in (map['names'] as List<dynamic>)) n as String],
  );
}

final asmaCollectionProvider = FutureProvider<AsmaCollection>((ref) async =>
    parseAsmaCollection(await rootBundle.loadString('assets/asma/asma.json')));
