import 'tts_service_io.dart' if (dart.library.html) 'tts_service_web.dart'
    as impl;

/// Outcome of a device-TTS call: either a written audio file, a live spoken
/// utterance (web), or an error message.
class TtsResult {
  const TtsResult({
    this.path,
    this.spoken = false,
    this.error,
    this.missingVoice = false,
    this.missingModel = false,
  });

  final String? path;
  final bool spoken;
  final String? error;

  /// True when the phone has no TTS voice for one of the languages in the
  /// text, so the user has to install it in Android's Text-to-speech settings.
  final bool missingVoice;

  /// True when on-device TTS needs a model pack that is not downloaded yet.
  final bool missingModel;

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

/// Voice-clones [text]: the on-device Nara voice first speaks it, then the
/// OpenVoice tone converter re-sings that speech in [refPath]'s voice.
/// The result is written to [outPath] as a 22.05 kHz mono WAV.
Future<TtsResult> cloneVoice({
  required String text,
  required String voice,
  required String speed,
  required String refPath,
  required String outPath,
}) =>
    impl.cloneVoice(
      text: text,
      voice: voice,
      speed: speed,
      refPath: refPath,
      outPath: outPath,
    );

/// Stops any utterance started by [speakText].
Future<void> stopSpeaking() => impl.stopSpeaking();

/// Whether the phone has a TTS voice for [lang] ('my' Burmese, 'en' English).
Future<bool> hasTtsLanguage(String lang) => impl.hasLanguage(lang);

/// Opens Android's Text-to-speech settings so a missing voice can be installed.
Future<void> openTtsSettings() => impl.openSettings();
