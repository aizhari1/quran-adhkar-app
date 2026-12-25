/// The recogniser itself, on the phone.
///
/// A greedy CTC decode of what the microphone heard, through sherpa-onnx, with
/// no language model and no lexicon: the model writes the letters it heard and
/// nothing else is guessed on top. The audio never leaves the device.
library;

import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'model_store.dart';

class RecitationEngine {
  RecitationEngine._();

  static final RecitationEngine instance = RecitationEngine._();

  sherpa.OfflineRecognizer? _recognizer;
  bool _loading = false;

  bool get isLoaded => _recognizer != null;

  /// Loads the two files into the recogniser. Safe to call repeatedly.
  Future<void> ensureLoaded() async {
    if (_recognizer != null) return;
    if (_loading) {
      while (_loading) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      return;
    }
    _loading = true;
    try {
      sherpa.initBindings();
      final model = await RecitationModel.modelPath();
      final tokens = await RecitationModel.tokensPath();
      final config = sherpa.OfflineRecognizerConfig(
        model: sherpa.OfflineModelConfig(
          zipformerCtc:
              sherpa.OfflineZipformerCtcModelConfig(model: model.path),
          tokens: tokens.path,
          numThreads: 1,
          debug: false,
          provider: 'cpu',
        ),
      );
      _recognizer = sherpa.OfflineRecognizer(config);
    } finally {
      _loading = false;
    }
  }

  /// The letters the model heard in [samples], which must be 16 kHz mono.
  String transcribe(Float32List samples) {
    final recognizer = _recognizer;
    if (recognizer == null) {
      throw StateError('the recogniser is not loaded');
    }
    if (samples.isEmpty) return '';
    final stream = recognizer.createStream();
    try {
      stream.acceptWaveform(samples: samples, sampleRate: 16000);
      recognizer.decode(stream);
      return recognizer.getResult(stream).text;
    } finally {
      stream.free();
    }
  }

  void dispose() {
    _recognizer?.free();
    _recognizer = null;
  }
}
