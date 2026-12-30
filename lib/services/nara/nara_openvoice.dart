import 'dart:typed_data';

import 'nara_dsp.dart';
import 'nara_onnx.dart';

/// OpenVoice v2 tone converter, exported to ONNX
/// (`seasonstudio/openvoice_tone_clone_onnx`). Both stages run fully
/// on-device through the bundled ONNX Runtime:
///  - `tone_color_extract_model.onnx`: STFT magnitude -> 256-d speaker style
///  - `tone_clone_model.onnx`       : source Fourier magnitudes + the target
///    style -> 22050 Hz speech in the reference speaker's voice
///
/// This is the "OpenVoice" half of the voice-clone system; the source speech
/// is produced on-device by the Nara Mini (Myanmar TTS) engine.
const int _nfft = 1024;
const int _hop = 256;
const int _bins = _nfft ~/ 2 + 1; // 513
const int _outRate = 22050;
const int _styleDims = 256;

/// Writes a cloned WAV (22050 Hz, mono, 16-bit) into [outPath].
///
/// [sourceAudio]/[sourceRate] is speech at 24 kHz from the Nara engine;
/// [refAudio]/[refRate] is the reference clip the voice is cloned from.
/// [extractModelPath] and [cloneModelPath] point at the downloaded ONNX files.
Future<Uint8List> openVoiceCloneWav({
  required String extractModelPath,
  required String cloneModelPath,
  required Float32List sourceAudio,
  required int sourceRate,
  required Float32List refAudio,
  required int refRate,
  double tau = 0.3,
}) async {
  final Float32List src =
      normalizeLevel(resampleLinear(sourceAudio, sourceRate, _outRate));
  final Float32List ref =
      normalizeLevel(resampleLinear(refAudio, refRate, _outRate));

  final Float32List srcMag = stftMagnitude(src, nfft: _nfft, hop: _hop);
  final Float32List refMag = stftMagnitude(ref, nfft: _nfft, hop: _hop);
  final int srcFrames = srcMag.length ~/ _bins;
  final int refFrames = refMag.length ~/ _bins;
  if (srcFrames == 0 || refFrames == 0) {
    throw StateError('Reference audio is too short to extract a voice.');
  }

  final OrtSession extract =
      OrtSession.open(extractModelPath, threads: 2);
  try {
    final Map<String, OrtOutput> srcOut = extract.run(
      <String, OrtInput>{'input': OrtInput.float32(srcMag, [1, srcFrames, _bins])},
      <String>['632'],
    );
    final Map<String, OrtOutput> refOut = extract.run(
      <String, OrtInput>{'input': OrtInput.float32(refMag, [1, refFrames, _bins])},
      <String>['632'],
    );
    final Float32List srcTone = _styleToTone(srcOut['632']!.floats!);
    final Float32List dstTone = _styleToTone(refOut['632']!.floats!);
    return _runClone(cloneModelPath, srcMag, srcFrames, srcTone, dstTone, tau);
  } finally {
    extract.dispose();
  }
}

Float32List _styleToTone(Float32List flat) {
  if (flat.length != _styleDims) {
    throw StateError(
        'Unexpected style output length ${flat.length} (expected $_styleDims).');
  }
  return flat;
}

Uint8List _runClone(
  String cloneModelPath,
  Float32List srcMag,
  int srcFrames,
  Float32List srcTone,
  Float32List dstTone,
  double tau,
) {
  final Float32List channelsFirst =
      transposeBinsFirst(srcMag, srcFrames, _bins);
  final Int64List audioLength = Int64List(1)..[0] = srcFrames;
  final Float32List tauIn = Float32List(1)..[0] = tau.toDouble();
  final OrtSession clone = OrtSession.open(cloneModelPath, threads: 4);
  try {
    final Map<String, OrtOutput> out = clone.run(
      <String, OrtInput>{
        'audio': OrtInput.float32(channelsFirst, [1, _bins, srcFrames]),
        'audio_length': OrtInput.int64(audioLength, [1]),
        'src_tone': OrtInput.float32(srcTone, [1, _styleDims, 1]),
        'dest_tone': OrtInput.float32(dstTone, [1, _styleDims, 1]),
        'tau': OrtInput.float32(tauIn, [1]),
      },
      <String>['4831'],
    );
    final Float32List audio = out['4831']!.floats!;
    return encodeWav16(audio, _outRate).buffer.asUint8List();
  } finally {
    clone.dispose();
  }
}