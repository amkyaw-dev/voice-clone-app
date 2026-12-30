import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' show sqrt;
import 'dart:typed_data';

import 'asr_ctc.dart';
import 'nara/nara_dsp.dart' show decodeWav16, resampleLinear;
import 'nara/nara_onnx.dart';

/// omniASR-CTC-300M runs on the phone; iOS ships no bundled ORT yet.
bool get asrSupported => Platform.isAndroid;

const int _asrRate = 16000;

Future<String> transcribeWav({
  required String modelDir,
  required List<int> wavBytes,
}) {
  final Uint8List input =
      wavBytes is Uint8List ? wavBytes : Uint8List.fromList(wavBytes);
  // ONNX + CTC over long clips is heavy; keep it off the UI isolate.
  return Isolate.run<String>(() {
    final ({Float32List samples, int rate}) wav = decodeWav16(input);
    final Float32List samples = wav.rate == _asrRate
        ? wav.samples
        : resampleLinear(wav.samples, wav.rate, _asrRate);
    return _decode(samples, modelDir);
  });
}

String _decode(Float32List samples, String modelDir) {
  final Float32List normalized = _zeroMeanUnitVariance(samples);
  final Map<String, dynamic> vocab = jsonDecode(
          File('$modelDir/vocab.json').readAsStringSync())
      as Map<String, dynamic>;
  final Map<int, String> idToToken = <int, String>{};
  for (final MapEntry<String, dynamic> e in vocab.entries) {
    idToToken[e.value as int] = e.key;
  }

  final OrtSession session = OrtSession.open(
    '$modelDir/onnx/model_quantized.onnx',
    threads: 4,
  );
  try {
    final OrtOutput out = session.run(
      <String, OrtInput>{
        'input_values': OrtInput.float32(normalized, <int>[1, normalized.length]),
      },
      <String>['logits'],
    )['logits']!;
    final List<int> ids = _argmaxFrames(out);
    return greedyCtcText(ids, idToToken, vocab['<pad>'] as int);
  } finally {
    session.dispose();
  }
}

/// (x - mean) / sqrt(var + 1e-7) — the Wav2Vec2FeatureExtractor normalisation
/// the checkpoint was trained with.
Float32List _zeroMeanUnitVariance(Float32List x) {
  if (x.isEmpty) return x;
  double sum = 0;
  for (final double v in x) {
    sum += v;
  }
  final double mean = sum / x.length;
  double sq = 0;
  for (final double v in x) {
    final double d = v - mean;
    sq += d * d;
  }
  final double variance = sq / x.length;
  final double scale = 1.0 / sqrt(variance + 1e-7);
  final Float32List out = Float32List(x.length);
  for (int i = 0; i < x.length; i++) {
    out[i] = (x[i] - mean) * scale;
  }
  return out;
}

List<int> _argmaxFrames(OrtOutput logits) {
  final Float32List data = logits.floats!;
  final int frames = logits.shape[1];
  final int vocab = logits.shape[2];
  final List<int> ids = List<int>.filled(frames, 0);
  for (int f = 0; f < frames; f++) {
    final int base = f * vocab;
    int best = 0;
    double bestScore = data[base];
    for (int v = 1; v < vocab; v++) {
      final double score = data[base + v];
      if (score > bestScore) {
        bestScore = score;
        best = v;
      }
    }
    ids[f] = best;
  }
  return ids;
}