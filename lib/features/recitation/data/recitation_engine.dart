/// The recogniser itself, on the phone.
///
/// A greedy CTC decode of what the microphone heard, through sherpa-onnx, with
/// no language model and no lexicon: the model writes the letters it heard and
/// nothing else is guessed on top. The audio never leaves the device.
library;

import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'model_store.dart';

/// Whether the phoneme recogniser is the one offered on the recitation screen.
///
/// The older model stays in the app and answers whenever this one has not been
/// downloaded or has failed, so the switch is one line and nothing is lost.
const bool kPhonemeEngine = true;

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

/// The phoneme recogniser, on the phone.
///
/// A streaming zipformer2 CTC model: 16 kHz mono, 80-dim kaldi fbank with a
/// povey window, 48-frame chunks, no language model anywhere. It writes the
/// phonemes it heard and nothing is guessed on top of them, which is the whole
/// reason this model is worth 73 MB: an LM silently repairs a reciter's mistake,
/// and a screen that repairs what it heard cannot tell him what he said.
///
/// This sits beside [RecitationEngine] rather than replacing it: the older model
/// stays loaded as the fallback until this one has proved itself on his phone.
class PhonemeEngine {
  PhonemeEngine._();

  static final PhonemeEngine instance = PhonemeEngine._();

  sherpa.OnlineRecognizer? _recognizer;
  bool _loading = false;

  bool get isLoaded => _recognizer != null;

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
      final model = await PhonemeModel.modelPath();
      final tokens = await PhonemeModel.tokensPath();
      final config = sherpa.OnlineRecognizerConfig(
        feat: sherpa.FeatureConfig(sampleRate: 16000, featureDim: 80),
        model: sherpa.OnlineModelConfig(
          zipformer2Ctc:
              sherpa.OnlineZipformer2CtcModelConfig(model: model.path),
          tokens: tokens.path,
          numThreads: 2,
          modelType: 'zipformer2_ctc',
          provider: 'cpu',
          debug: false,
        ),
        // One take is one utterance: no endpoint rule cuts it short.
        enableEndpoint: false,
      );
      _recognizer = sherpa.OnlineRecognizer(config);
    } finally {
      _loading = false;
    }
  }

  /// The symbols the model heard in [samples], which must be 16 kHz mono.
  String transcribe(Float32List samples) {
    final recognizer = _recognizer;
    if (recognizer == null) {
      throw StateError('the phoneme recogniser is not loaded');
    }
    if (samples.isEmpty) return '';
    final stream = recognizer.createStream();
    try {
      stream.acceptWaveform(samples: samples, sampleRate: 16000);
      stream.inputFinished();
      // One decode call consumes one chunk of a cache-aware streaming model.
      // The take has to be decoded chunk by chunk until the stream is empty,
      // or only its opening half-second is ever heard — which is exactly what
      // came back from the phone: fourteen symbols for four and a half seconds
      // of clear speech.
      while (recognizer.isReady(stream)) {
        recognizer.decode(stream);
      }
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
