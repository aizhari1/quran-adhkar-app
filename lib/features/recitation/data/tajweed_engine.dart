/// TajweedFormer V4, the Quran Lab recogniser, as the app talks to it.
///
/// The audio goes down as the samples this app already recorded, and what
/// comes back is what the model heard: the sounds, when each one started and
/// ended, and how sure it is. Nothing here judges a recitation. The comparison
/// with the ayah is in `tajweed_match.dart`, and it says what was heard.
///
/// Off unless the build carries a Quran Lab key: without one every call throws
/// [TajweedUnavailable] and the screen keeps the sherpa model.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';

class TajweedUnavailable implements Exception {
  const TajweedUnavailable(this.code, this.message, {this.step, this.fix});

  /// The SDK's own code: `needs_connection`, `reference_missing`,
  /// `runtime_unsupported`, `invalid_key` and the rest of their list.
  final String code;
  final String message;

  /// Which call failed: `prepare`, `units` or `recognize`.
  final String? step;

  /// The SDK's one line on what to do about it.
  final String? fix;

  @override
  String toString() => 'TajweedUnavailable($code): $message';
}

/// One sound the model heard, in the take's own time.
class HeardToken {
  const HeardToken({
    required this.id,
    required this.name,
    required this.firstMs,
    required this.lastMs,
    required this.confidence,
  });

  final int id;
  final String name;
  final int firstMs;
  final int lastMs;
  final double confidence;

  static HeardToken fromMap(Map<Object?, Object?> map) => HeardToken(
        id: (map['id'] as num).toInt(),
        name: map['name'] as String? ?? '',
        firstMs: (map['firstMs'] as num?)?.toInt() ?? 0,
        lastMs: (map['lastMs'] as num?)?.toInt() ?? 0,
        confidence: (map['confidence'] as num?)?.toDouble() ?? 0,
      );
}

/// What an ayah should sound like, as the model's own units.
class AyahUnits {
  const AyahUnits({required this.units, required this.wordBar});

  final List<int> units;

  /// The unit id that separates one word from the next.
  final int wordBar;
}

class TajweedEngine {
  TajweedEngine._();

  static final TajweedEngine instance = TajweedEngine._();

  static const MethodChannel _channel = MethodChannel('athkar/tajweed');
  static const EventChannel _events = EventChannel('athkar/tajweed_events');

  StreamSubscription<dynamic>? _progress;

  /// Whether this build carries a key and the platform has the SDK.
  Future<bool> available() async {
    try {
      final answer = await _channel.invokeMapMethod<String, Object?>('available');
      return answer?['key'] == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Downloads the model once (55.5 MB) and opens it. Safe to call again: the
  /// second call finds it on the phone and returns.
  Future<void> prepare({void Function(int done, int total)? onProgress}) async {
    await _progress?.cancel();
    if (onProgress != null) {
      _progress = _events.receiveBroadcastStream().listen((event) {
        if (event is! Map) return;
        if (event['type'] == 'progress') {
          final done = (event['done'] as num?)?.toInt() ?? 0;
          final total = (event['total'] as num?)?.toInt() ?? 0;
          onProgress(done, total);
        }
      }, onError: (_) {});
    }
    try {
      await _channel.invokeMethod<bool>('prepare');
    } on PlatformException catch (error) {
      throw _from(error, 'prepare');
    } on MissingPluginException {
      throw const TajweedUnavailable(
          'unavailable', 'the recogniser is not in this build',
          step: 'prepare');
    }
  }

  /// The SDK's code and its own sentence, kept rather than flattened into one
  /// message: what failed is what the screen has to say.
  static TajweedUnavailable _from(PlatformException error, String step) {
    final details = error.details;
    String? field(String key) =>
        details is Map && details[key] is String ? details[key] as String : null;
    return TajweedUnavailable(
      field('code') ?? error.code,
      field('message') ?? error.message ?? error.code,
      step: field('step') ?? step,
      fix: field('fix'),
    );
  }

  /// The expected sounds of one ayah, in order.
  Future<AyahUnits> units({required int surah, required int ayah}) async {
    try {
      final answer = await _channel.invokeMapMethod<String, Object?>(
        'units',
        <String, Object>{'surah': surah, 'ayah': ayah},
      );
      final units = (answer?['units'] as List<Object?>? ?? const <Object?>[])
          .map((e) => (e as num).toInt())
          .toList(growable: false);
      return AyahUnits(
        units: units,
        wordBar: (answer?['wordBar'] as num?)?.toInt() ?? 0,
      );
    } on PlatformException catch (error) {
      throw _from(error, 'units');
    } on MissingPluginException {
      throw const TajweedUnavailable(
          'unavailable', 'the recogniser is not in this build',
          step: 'units');
    }
  }

  /// One take: the samples in, what the model heard out.
  Future<List<HeardToken>> recognize(
    Float32List samples, {
    int sampleRate = 16000,
  }) async {
    if (samples.isEmpty) return const <HeardToken>[];
    try {
      final answer = await _channel.invokeMapMethod<String, Object?>(
        'recognize',
        <String, Object>{
          'samples': samples.map((s) => s.toDouble()).toList(growable: false),
          'sampleRate': sampleRate,
        },
      );
      final tokens = answer?['tokens'] as List<Object?>? ?? const <Object?>[];
      return tokens
          .whereType<Map<Object?, Object?>>()
          .map(HeardToken.fromMap)
          .toList(growable: false);
    } on PlatformException catch (error) {
      throw _from(error, 'recognize');
    } on MissingPluginException {
      throw const TajweedUnavailable(
          'unavailable', 'the recogniser is not in this build',
          step: 'recognize');
    }
  }

  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _progress?.cancel();
    _progress = null;
    await cancel();
  }
}
