import 'asr_service_io.dart' if (dart.library.html) 'asr_service_web.dart'
    as impl;

/// Pack id of the on-device speech-to-text model (omniASR-CTC-300M int8 ONNX).
const String kAsrPackId = 'asr';

/// Whether this build can run speech-to-text on-device.
bool get asrSupported => impl.asrSupported;

/// Transcribes mono audio in a WAV container using the downloaded ASR pack.
///
/// The clip may be any sample rate; it is resampled to the 16 kHz input the
/// model expects. Throws when the model is missing or the audio is invalid.
Future<String> transcribeWav({
  required String modelDir,
  required List<int> wavBytes,
}) =>
    impl.transcribeWav(modelDir: modelDir, wavBytes: wavBytes);