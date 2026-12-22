import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The page → ayah index the app needs even though it shows printed pages.
///
/// The reader draws the plate, not this text, but a page still has to know which
/// surah it belongs to (the continue-reading card, the khatma bar), and search
/// still has to answer which page an ayah is on. That is all this is for; it is
/// not a second mushaf.
final mushafProvider = FutureProvider<List<dynamic>>((ref) async =>
    jsonDecode(await rootBundle.loadString('assets/quran/quran.json'))
        as List<dynamic>);
