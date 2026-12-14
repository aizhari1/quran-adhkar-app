import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// The online door to the حكم: the Dorar encyclopedia's own search.
///
/// Everything here follows the contract their page states, field for field
/// (https://dorar.net/api-services/hadith): GET /api/v1/hadith/search with a
/// bearer token, `q` of 2 to 200 characters, `limit` of 1 to 10, and a response
/// of `meta` and `data` where each item carries id, text, narrator, muhaddith,
/// source, page_or_number, grade, degree, takhrij, url, services and includes.
///
/// `highlight` is sent as 0 so the text comes back exactly as they print it:
/// their page does not say which marker highlight=1 inserts, and guessing it
/// would mean the app writing markup into a hadith's words.
///
/// Nothing is stored. Their terms forbid keeping the encyclopedia outside the
/// site and allow only copying a search result for benefit, so this is a live
/// query every time and there is no cache.
const String kDorarSearchUrl = 'https://dorar.net/api/v1/hadith/search';

/// The token is issued by hand, after their review of the request. It is read
/// from the build so it never sits in the repository:
///   flutter build apk --dart-define=DORAR_TOKEN=…
const String kDorarToken = String.fromEnvironment('DORAR_TOKEN');

/// One hadith as their search returns it.
class DorarHit {
  const DorarHit({
    required this.id,
    required this.text,
    required this.narrator,
    required this.muhaddith,
    required this.source,
    required this.pageOrNumber,
    required this.grade,
    required this.degree,
    required this.takhrij,
    required this.url,
  });

  final String id;
  final String text;
  final String narrator;
  final String muhaddith;
  final String source;
  final String pageOrNumber;
  final String grade;
  final int degree;
  final String takhrij;

  /// The page this hadith sits on at dorar.net. Their terms require it to be
  /// shown, and clickable, wherever a result is shown.
  final String url;

  static DorarHit fromJson(Map<String, dynamic> json) => DorarHit(
        id: '${json['id'] ?? ''}',
        text: '${json['text'] ?? ''}',
        narrator: '${json['narrator'] ?? ''}',
        muhaddith: '${json['muhaddith'] ?? ''}',
        source: '${json['source'] ?? ''}',
        pageOrNumber: '${json['page_or_number'] ?? ''}',
        grade: '${json['grade'] ?? ''}',
        degree: (json['degree'] as num?)?.toInt() ?? 0,
        takhrij: '${json['takhrij'] ?? ''}',
        url: '${json['url'] ?? ''}',
      );
}

class DorarResult {
  const DorarResult({required this.query, required this.returned, required this.hits});

  final String query;
  final int returned;
  final List<DorarHit> hits;

  static DorarResult fromJson(Map<String, dynamic> json) {
    final meta = (json['meta'] as Map<String, dynamic>?) ?? const {};
    final data = (json['data'] as List<dynamic>?) ?? const [];
    return DorarResult(
      query: '${meta['query'] ?? ''}',
      returned: (meta['returned'] as num?)?.toInt() ?? data.length,
      hits: [
        for (final item in data) DorarHit.fromJson(item as Map<String, dynamic>),
      ],
    );
  }
}

/// Why a search could not be answered. Their error codes name these, so the
/// screen can say what happened instead of guessing.
enum DorarFailure {
  noToken,
  offline,
  tokenInvalid,
  notEntitled,
  invalidRequest,
  rateLimited,
  serviceDown,
  unknown,
}

class DorarException implements Exception {
  const DorarException(this.kind);
  final DorarFailure kind;
}

class DorarClient {
  DorarClient({required this.token, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final String token;
  final http.Client _http;

  Future<DorarResult> search(String query) async {
    if (token.isEmpty) throw const DorarException(DorarFailure.noToken);
    final uri = Uri.parse(kDorarSearchUrl).replace(queryParameters: {
      'q': query,
      'limit': '10',
      'highlight': '0',
    });
    http.Response response;
    try {
      response = await _http.get(uri, headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });
    } on SocketException {
      throw const DorarException(DorarFailure.offline);
    } on http.ClientException {
      throw const DorarException(DorarFailure.offline);
    }
    switch (response.statusCode) {
      case 200:
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        return DorarResult.fromJson(body as Map<String, dynamic>);
      case 401:
        throw const DorarException(DorarFailure.tokenInvalid);
      case 403:
        throw const DorarException(DorarFailure.notEntitled);
      case 422:
        throw const DorarException(DorarFailure.invalidRequest);
      case 429:
        throw const DorarException(DorarFailure.rateLimited);
      case 503:
        throw const DorarException(DorarFailure.serviceDown);
    }
    throw const DorarException(DorarFailure.unknown);
  }
}

final dorarClientProvider =
    Provider<DorarClient>((ref) => DorarClient(token: kDorarToken));
