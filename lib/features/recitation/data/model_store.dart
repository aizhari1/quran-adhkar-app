/// The recitation model, fetched once onto the phone.
///
/// The model is 34 MiB and does not travel inside the APK: it is downloaded on
/// first use, over the reader's own connection, with the size shown before the
/// download starts. The URL is pinned to one commit on Hugging Face and the
/// bytes are checked against a known SHA-256 before the file is used, so a
/// changed or truncated file is refused rather than loaded.
///
/// The audio never leaves the phone. The recogniser runs here, on the file this
/// store wrote.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class RecitationModel {
  /// The model card's commit. Pinning it means a later upload to the same
  /// repository cannot change what the app downloads.
  static const commit = '89fa27a5f643fe6c565725f7869a7312337d9e3c';
  static const repo = 'Abdou/quran-asr-small';

  static const modelFile = 'model.int8.onnx';
  static const tokensFile = 'tokens.txt';

  static const modelBytes = 36081762;
  static const tokensBytes = 180;

  static const modelSha256 =
      '88f9df290d57b8890275d79187b77515aeeb12626a42bc76cbd0f8bfcaff00f0';
  static const tokensSha256 =
      '75b53814499cee84a07c7b7a318524d30bcaf84273c0f8b28a04176023e8c74f';

  static Uri url(String file) => Uri.parse(
      'https://huggingface.co/$repo/resolve/$commit/$file');

  /// Where the two files live on this phone.
  static Future<Directory> directory() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/recitation');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<File> modelPath() async =>
      File('${(await directory()).path}/$modelFile');

  static Future<File> tokensPath() async =>
      File('${(await directory()).path}/$tokensFile');

  /// Whether both files are on disk, the right size, and the right bytes.
  static Future<bool> isReady() async {
    final model = await modelPath();
    final tokens = await tokensPath();
    if (!await model.exists() || !await tokens.exists()) return false;
    if (await model.length() != modelBytes) return false;
    if (await tokens.length() != tokensBytes) return false;
    return await sha256Of(model) == modelSha256 &&
        await sha256Of(tokens) == tokensSha256;
  }

  /// Downloads both files, resuming a partial model file rather than starting
  /// again. [onProgress] reports bytes written and the total expected.
  ///
  /// [fetchFile] is shared with [PhonemeModel] so the two downloads resume and
  /// verify the same way.
  static Future<void> download({
    void Function(int received, int total)? onProgress,
  }) async {
    final dir = await directory();
    await fetchFile(
      url(modelFile),
      File('${dir.path}/$modelFile'),
      modelBytes,
      modelSha256,
      onProgress,
    );
    await fetchFile(
      url(tokensFile),
      File('${dir.path}/$tokensFile'),
      tokensBytes,
      tokensSha256,
      null,
    );
  }

  static Future<void> fetchFile(
    Uri uri,
    File target,
    int expectedBytes,
    String expectedSha,
    void Function(int received, int total)? onProgress,
  ) async {
    var have = await target.exists() ? await target.length() : 0;
    if (have > expectedBytes) {
      await target.delete();
      have = 0;
    }
    if (have == expectedBytes) {
      if (await sha256Of(target) == expectedSha) {
        onProgress?.call(have, expectedBytes);
        return;
      }
      await target.delete();
      have = 0;
    }
    final client = http.Client();
    try {
      final request = http.Request('GET', uri);
      if (have > 0) request.headers['Range'] = 'bytes=$have-';
      final response = await client.send(request);
      if (response.statusCode != 200 && response.statusCode != 206) {
        throw HttpException('model download failed: ${response.statusCode}',
            uri: uri);
      }
      // A server that ignores Range sends the whole file; start over cleanly.
      final append = response.statusCode == 206;
      final sink = target.openWrite(
          mode: append ? FileMode.append : FileMode.write);
      var received = append ? have : 0;
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(received, expectedBytes);
        }
      } finally {
        await sink.flush();
        await sink.close();
      }
    } finally {
      client.close();
    }
    if (await target.length() != expectedBytes) {
      throw const FileSystemException('model download is incomplete');
    }
    if (await sha256Of(target) != expectedSha) {
      await target.delete();
      throw const FileSystemException('model file failed its checksum');
    }
  }
}

/// SHA-256 of a file, read in chunks so a 34 MiB model does not sit in memory.
Future<String> sha256Of(File file) async {
  final digest = await sha256.bind(file.openRead()).first;
  return digest.toString();
}

/// The phoneme recogniser, fetched once onto the phone.
///
/// zipformer_p_arabic_v3.int8.onnx from Quran-Lab, redistributed under the
/// Quran-Lab No-Profit License 1.3 — see the release it is fetched from, which
/// says whose model it is and that the app charges for nothing it powers. It is
/// 72,705,392 bytes and does not travel inside the APK: the app fetches it on
/// first use, with the size shown before the download starts, checks the bytes
/// against the hash pinned here, and refuses anything else.
///
/// The symbol table is not downloaded: without it the CTC output decodes to
/// garbage, and a 2.6 KB file is not worth a second round trip.
class PhonemeModel {
  static const fileName = 'zipformer_p_arabic_v3.int8.onnx';
  static const modelBytes = 72705392;
  static const modelSha256 =
      '6a5ddafa9c5e5c01260d30264031b341785bdc152e9ef1d569b41c8c278508eb';
  static const tokensAsset = 'assets/recitation/tokens_v3.txt';

  static Uri get url => Uri.parse(
      'https://github.com/aizhari1/quran-adhkar-app/releases/download/'
      'asr-model-zipformer-v3/$fileName');

  static Future<Directory> directory() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/phoneme');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<File> modelPath() async =>
      File('${(await directory()).path}/$fileName');

  /// The symbol table, written out of the bundle once so sherpa can read it.
  static Future<File> tokensPath() async {
    final file = File('${(await directory()).path}/tokens.txt');
    if (await file.exists() && await file.length() > 0) return file;
    final data = await rootBundle.load(tokensAsset);
    await file.writeAsBytes(data.buffer.asUint8List(
        data.offsetInBytes, data.lengthInBytes));
    return file;
  }

  static Future<bool> isReady() async {
    final model = await modelPath();
    if (!await model.exists()) return false;
    if (await model.length() != modelBytes) return false;
    return await sha256Of(model) == modelSha256;
  }

  static Future<void> download({
    void Function(int received, int total)? onProgress,
  }) async {
    final dir = await directory();
    await RecitationModel.fetchFile(
      url,
      File('${dir.path}/$fileName'),
      modelBytes,
      modelSha256,
      onProgress,
    );
    await tokensPath();
  }
}
