import 'dart:typed_data';

import 'nara_dsp.dart';
import 'nara_onnx.dart';

/// OpenVoice V2 tone color converter (`Hinotsuba/OpenVoice-ONNX-v2`), run
/// fully on-device through the bundled ONNX Runtime:
///  - `tone_extract.onnx`: STFT magnitude `[1, frames, 513]` -> 256-d speaker
///    embedding `tone_embedding`
///  - `tone_color.onnx`  : source magnitude `[1, 513, frames]` plus the source
///    and target embeddings -> mono 22050 Hz speech `converted_audio`
///
/// Audio is mono float32 at 22050 Hz; the spectrogram follows upstream
/// `spectrogram_torch` (1024/256, periodic Hann, 384-sample reflect padding,
/// linear magnitude sqrt(re² + im² + 1e-6)).
const int _nfft = 1024;
const int _hop = 256;
const int _reflectPad = 384;
const int _bins = _nfft ~/ 2 + 1; // 513
const int _rate = 22050;
const int _dims = 256;

/// The exported converter carries a fixed `[1, 192, 32768]` noise tensor, so
/// one call handles at most 32768 frames (~380 s at 22050 Hz).
const int _maxFrames = 32768;

/// Writes a cloned WAV (22050 Hz, mono, 16-bit) into [outPath] bytes.
///
/// [sourceAudio]/[sourceRate] is the speech to re-voice (24 kHz from Nara);
/// [refAudio]/[refRate] is the reference clip the voice is cloned from.
Future<Uint8List> openVoiceCloneWav({
  required String extractModelPath,
  required String colorModelPath,
  required Float32List sourceAudio,
  required int sourceRate,
  required Float32List refAudio,
  required int refRate,
  double tau = 0.3,
}) async {
  final Float32List src =
      normalizeLevel(resampleLinear(sourceAudio, sourceRate, _rate));
  final Float32List ref =
      normalizeLevel(resampleLinear(refAudio, refRate, _rate));
  final Float32List srcMag =
      stftMagnitude(src, nfft: _nfft, hop: _hop, pad: _reflectPad);
  final Float32List refMag =
      stftMagnitude(ref, nfft: _nfft, hop: _hop, pad: _reflectPad);
  final int srcFrames = srcMag.length ~/ _bins;
  final int refFrames = refMag.length ~/ _bins;
  if (srcFrames == 0 || refFrames == 0) {
    throw StateError('Reference audio is too short to extract a voice.');
  }
  if (srcFrames > _maxFrames) {
    throw StateError('Audio is longer than the tone converter handles.');
  }

  final OrtSession extract = OrtSession.open(extractModelPath, threads: 2);
  final Float32List srcTone;
  final Float32List dstTone;
  try {
    srcTone = _embedding(extract, srcMag, srcFrames);
    dstTone = _embedding(extract, refMag, refFrames);
  } finally {
    extract.dispose();
  }

  final Float32List channelsFirst =
      transposeBinsFirst(srcMag, srcFrames, _bins);
  final OrtSession color = OrtSession.open(colorModelPath, threads: 4);
  try {
    final Map<String, OrtOutput> out = color.run(
      <String, OrtInput>{
        'audio': OrtInput.float32(channelsFirst, [1, _bins, srcFrames]),
        'audio_length': OrtInput.int64(
            Int64List(1)..[0] = srcFrames, [1]),
        'src_tone': OrtInput.float32(srcTone, [1, _dims, 1]),
        'dest_tone': OrtInput.float32(dstTone, [1, _dims, 1]),
        'tau': OrtInput.float32(Float32List(1)..[0] = tau, [1]),
      },
      <String>['converted_audio'],
    );
    final Float32List audio = out['converted_audio']!.floats!;
    return encodeWav16(audio, _rate).buffer.asUint8List();
  } finally {
    color.dispose();
  }
}

Float32List _embedding(OrtSession extract, Float32List mag, int frames) {
  final Map<String, OrtOutput> out = extract.run(
    <String, OrtInput>{
      'input': OrtInput.float32(mag, [1, frames, _bins]),
    },
    <String>['tone_embedding'],
  );
  final Float32List flat = out['tone_embedding']!.floats!;
  if (flat.length != _dims) {
    throw StateError(
        'Unexpected speaker embedding length ${flat.length} (expected $_dims).');
  }
  return flat;
}
