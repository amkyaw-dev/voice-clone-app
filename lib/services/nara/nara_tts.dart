/// On-device Nara Mini v1 (Kokoro ONNX) synthesis: text -> phonemes ->
/// tokens -> encoder -> decoder -> WAV, mirroring the model's `synthesize.py`.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'nara_g2p.dart';
import 'nara_onnx.dart';

const int kNaraSampleRate = 24000;
const int _limit = 200;
const int _maxTokens = 508;
const int _minSamples = 2400;
const int _silence = 4800; // 0.2s between clauses

/// The voice metadata plus the parsed vocabulary for one Nara voice pack.
class NaraVoice {
  NaraVoice({
    required this.voice,
    required this.vocab,
    required this.centers,
    required this.styles,
  });

  final String voice;
  final Map<String, int> vocab;
  final List<int> centers;
  final List<List<double>> styles;

  static NaraVoice fromJsonString(String json, {required String voiceId}) {
    final Map<String, dynamic> data =
        jsonDecode(json) as Map<String, dynamic>;
    final Map<String, dynamic> vocab = data['vocab'] as Map<String, dynamic>;
    final Map<String, int> vocabMap = vocab.map(
      (String k, dynamic v) => MapEntry<String, int>(k, v as int),
    );
    final List<dynamic> centersRaw = data['centers'] as List<dynamic>;
    final List<int> centers =
        centersRaw.map((dynamic v) => v as int).toList();
    final List<List<double>> styles = (data['styles'] as List<dynamic>)
        .map((dynamic row) => (row as List<dynamic>)
            .map((dynamic v) => (v as num).toDouble())
            .toList())
        .toList();
    return NaraVoice(
      voice: voiceId,
      vocab: vocabMap,
      centers: centers,
      styles: styles,
    );
  }
}

/// Splits long text into pieces the context window can hold (<= 200 chars).
List<String> _splitSpeech(String text) {
  final List<String> units = <String>[];
  for (final String sentence in text.split(RegExp(r'(?<=[။!?…\n])\s*'))) {
    for (final String clause in sentence.split(RegExp(r'(?<=၊)\s*'))) {
      String rest = clause;
      while (rest.length > _limit) {
        int cut = rest.lastIndexOf(' ', _limit - 1);
        if (cut <= 0) cut = _limit;
        units.add(rest.substring(0, cut));
        rest = rest.substring(cut).trimLeft();
      }
      if (rest.trim().isNotEmpty) units.add(rest.trim());
    }
  }
  final List<String> pieces = <String>[];
  String current = '';
  for (final String unit in units) {
    if (current.isNotEmpty && current.length + 1 + unit.length > _limit) {
      pieces.add(current);
      current = unit;
    } else {
      current = current.isEmpty ? unit : '$current $unit';
    }
  }
  if (current.isNotEmpty) pieces.add(current);
  return pieces;
}

/// Repeats each column (axis 2) of a [1, width, n] float tensor `reps[i]`
/// times, mirroring `np.repeat(x, reps, axis=2)`. ONNX tensors are laid out
/// channel-major ([batch, width, frames]), so in the flat arrays the frame
/// index runs fastest: `flat[c * n + i]` is channel c at frame i.
Float32List _repeatAxis2(
  Float32List src,
  int width,
  int n,
  List<int> reps,
) {
  int total = 0;
  for (final int r in reps) {
    total += r;
  }
  final Float32List out = Float32List(width * total);
  int f = 0;
  for (int i = 0; i < n; i++) {
    for (int r = 0; r < reps[i]; r++) {
      for (int c = 0; c < width; c++) {
        out[c * total + f] = src[c * n + i];
      }
      f++;
    }
  }
  return out;
}

/// Synthesises [text] with a downloaded Nara Mini v1 voice pack in
/// [modelDir] (encoder.onnx, decoder.onnx, voice.json) into [outPath].
Future<void> naraSynthesizeToFile({
  required String modelDir,
  required String voiceId,
  required String text,
  required NaraLexicon lexicon,
  required String Function(String) englishG2P,
  required String outPath,
  bool normalizeNumbers = true,
}) async {
  final File voiceFile = File('$modelDir/voice.json');
  if (!await voiceFile.exists()) {
    throw StateError('Model pack is incomplete: voice.json missing.');
  }
  final NaraVoice voice = NaraVoice.fromJsonString(
    await voiceFile.readAsString(),
    voiceId: voiceId,
  );

  final OrtSession encoder = OrtSession.open(
    '$modelDir/encoder.onnx',
    threads: 4,
  );
  final OrtSession decoder = OrtSession.open(
    '$modelDir/decoder.onnx',
    threads: 4,
  );
  final List<double> samples = <double>[];
  try {
    final String normalized =
        normalizeNumbers ? naraVerbalize(text) : text;
    for (final String piece in _splitSpeech(normalized)) {
      final String chars = naraPhonemize(
        naraEnglishTokens(naraPrepareNames(piece), englishG2P),
        lexicon,
      );
      final List<int> tokens = <int>[];
      for (final String c in chars.split('')) {
        final int? id = voice.vocab[c];
        if (id != null) tokens.add(id);
      }
      if (tokens.isEmpty) {
        continue;
      }
      if (tokens.length > _maxTokens) {
        throw StateError('A passage exceeds the phoneme context limit.');
      }

      final int index = _argmin(voice.centers, tokens.length);
      final List<double> style = voice.styles[index];

      final Int64List tokenTensor = Int64List(tokens.length + 2);
      tokenTensor[0] = 0;
      for (int i = 0; i < tokens.length; i++) {
        tokenTensor[i + 1] = tokens[i];
      }
      tokenTensor[tokens.length + 1] = 0;
      final Float32List styleData =
          Float32List.fromList(style.map((double v) => v).toList());

      final Map<String, OrtOutput> enc = encoder.run(
        <String, OrtInput>{
          'tokens': OrtInput.int64(tokenTensor, <int>[1, tokens.length + 2]),
          'style': OrtInput.float32(styleData, <int>[1, style.length]),
        },
        <String>['durations', 'prosody', 'text'],
      );

      final Int64List durations = enc['durations']!.int64s!;
      if (durations.length != tokens.length + 2) {
        throw StateError('Unexpected duration output length.');
      }
      int durSum = 0;
      for (final int d in durations) {
        if (d < 1 || durSum > 20000) {
          throw StateError('Invalid predicted duration.');
        }
        durSum += d;
      }
      if (durSum > 20000) {
        throw StateError('Invalid predicted duration.');
      }

      final Float32List prosody = enc['prosody']!.floats!;
      final Float32List textEnc = enc['text']!.floats!;
      final int prosodyWidth = enc['prosody']!.shape.length > 2
          ? enc['prosody']!.shape[1]
          : 640;
      final int textWidth = enc['text']!.shape.length > 2
          ? enc['text']!.shape[1]
          : 512;
      final List<int> reps = durations.toList();

      final Float32List prosodyExpanded =
          _repeatAxis2(prosody, prosodyWidth, durations.length, reps);
      final Float32List textExpanded =
          _repeatAxis2(textEnc, textWidth, durations.length, reps);

      final Map<String, OrtOutput> dec = decoder.run(
        <String, OrtInput>{
          'prosody':
              OrtInput.float32(prosodyExpanded, <int>[1, prosodyWidth, durSum]),
          'text': OrtInput.float32(textExpanded, <int>[1, textWidth, durSum]),
          'style': OrtInput.float32(styleData, <int>[1, style.length]),
        },
        <String>['audio'],
      );
      final Float32List audio = dec['audio']!.floats!;
      if (audio.length < _minSamples) {
        throw StateError('The model produced invalid audio.');
      }
      if (samples.isNotEmpty) {
        for (int i = 0; i < _silence; i++) {
          samples.add(0.0);
        }
      }
      for (final double s in audio) {
        if (!s.isFinite) {
          throw StateError('The model produced invalid audio.');
        }
        samples.add(s.clamp(-1.0, 1.0));
      }
    }
  } finally {
    encoder.dispose();
    decoder.dispose();
  }
  if (samples.isEmpty) {
    throw StateError('No speech was generated for this text.');
  }
  _writeWav(outPath, samples);
}

int _argmin(List<int> centers, int value) {
  int best = 0;
  int bestDiff = (centers[0] - value).abs();
  for (int i = 1; i < centers.length; i++) {
    final int diff = (centers[i] - value).abs();
    if (diff < bestDiff) {
      bestDiff = diff;
      best = i;
    }
  }
  return best;
}

void _writeWav(String path, List<double> samples) {
  final BytesBuilder bb = BytesBuilder(copy: false);
  void w32(int v) {
    bb.addByte(v & 0xff);
    bb.addByte((v >> 8) & 0xff);
    bb.addByte((v >> 16) & 0xff);
    bb.addByte((v >> 24) & 0xff);
  }

  void w16(int v) {
    bb.addByte(v & 0xff);
    bb.addByte((v >> 8) & 0xff);
  }

  final int dataBytes = samples.length * 2;
  bb.add('RIFF'.codeUnits);
  w32(36 + dataBytes);
  bb.add('WAVE'.codeUnits);
  bb.add('fmt '.codeUnits);
  w32(16);
  w16(1); // PCM
  w16(1); // mono
  w32(kNaraSampleRate);
  w32(kNaraSampleRate * 2);
  w16(2);
  w16(16);
  bb.add('data'.codeUnits);
  w32(dataBytes);
  for (final double s in samples) {
    w16((s * 32767).round().clamp(-32768, 32767));
  }
  File(path).writeAsBytesSync(bb.toBytes());
}