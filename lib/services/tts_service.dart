import 'tts_service_io.dart' if (dart.library.html) 'tts_service_web.dart'
    as impl;

/// Outcome of a device-TTS call: either a written audio file, a live spoken
/// utterance (web), or an error message.
class TtsResult {
  const TtsResult({this.path, this.spoken = false, this.error});

  final String? path;
  final bool spoken;
  final String? error;

  bool get ok => error == null;
}

/// Synthesises [text] with the device TTS engine and writes a WAV to [outPath].
Future<TtsResult> synthesizeSpeech({
  required String text,
  required String voice,
  required String speed,
  required String outPath,
}) =>
    impl.synthesizeSpeech(
      text: text,
      voice: voice,
      speed: speed,
      outPath: outPath,
    );

/// Speaks [text] immediately without writing a file.
Future<TtsResult> speakText({
  required String text,
  required String voice,
  required String speed,
}) =>
    impl.speakText(text: text, voice: voice, speed: speed);

/// Stops any utterance started by [speakText].
Future<void> stopSpeaking() => impl.stopSpeaking();
