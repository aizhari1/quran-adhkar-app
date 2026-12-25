/// The microphone, as samples the recogniser can read.
///
/// Records 16 kHz mono PCM, the rate the model was trained on, and hands back
/// the samples as floats in the range the recogniser expects. Nothing is
/// written to disk and nothing is uploaded.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

class MicCapture {
  MicCapture();

  final AudioRecorder _recorder = AudioRecorder();
  final BytesBuilder _bytes = BytesBuilder(copy: false);
  StreamSubscription<Uint8List>? _subscription;
  bool _recording = false;

  bool get isRecording => _recording;

  Future<bool> hasPermission() => _recorder.hasPermission();

  /// Starts recording. Returns false when the microphone was refused.
  Future<bool> start() async {
    if (_recording) return true;
    if (!await _recorder.hasPermission()) return false;
    _bytes.clear();
    final stream = await _recorder.startStream(const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: 16000,
      numChannels: 1,
    ));
    _subscription = stream.listen(_bytes.add);
    _recording = true;
    return true;
  }

  /// Stops and returns everything captured, as 16-bit mono at 16 kHz.
  Future<Float32List> stop() async {
    if (!_recording) return Float32List(0);
    _recording = false;
    await _recorder.stop();
    await _subscription?.cancel();
    _subscription = null;
    final raw = _bytes.takeBytes();
    final count = raw.length ~/ 2;
    final samples = Float32List(count);
    final view = ByteData.sublistView(raw);
    for (var i = 0; i < count; i++) {
      samples[i] = view.getInt16(i * 2, Endian.little) / 32768.0;
    }
    return samples;
  }

  Future<void> cancel() async {
    _recording = false;
    await _recorder.cancel();
    await _subscription?.cancel();
    _subscription = null;
    _bytes.clear();
  }

  Future<void> dispose() async {
    await cancel();
    await _recorder.dispose();
  }
}
