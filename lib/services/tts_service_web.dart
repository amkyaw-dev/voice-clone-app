// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

import 'pronunciation.dart';
import 'tts_service.dart';

double _rate(String speed) =>
    (double.tryParse(speed.replaceAll('x', '')) ?? 1.0).clamp(0.4, 2.0);

Future<TtsResult> speakText({
  required String text,
  required String voice,
  required String speed,
}) async {
  final String spoken = speechText(text);
  if (spoken.isEmpty) return const TtsResult(error: 'No text to read.');
  try {
    final html.SpeechSynthesis? synth = html.window.speechSynthesis;
    if (synth == null) return const TtsResult(error: 'No speech engine');
    synth.cancel();
    // One utterance per language run so Burmese and English each get a voice
    // that can pronounce them.
    for (final SpeechSegment segment in speechSegments(spoken)) {
      final html.SpeechSynthesisUtterance utterance =
          html.SpeechSynthesisUtterance(segment.text);
      utterance.lang = segment.lang == 'my' ? 'my-MM' : 'en-US';
      utterance.rate = _rate(speed);
      synth.speak(utterance);
    }
    return const TtsResult(spoken: true);
  } catch (e) {
    return TtsResult(error: '$e');
  }
}

/// The browser has no file synthesis; the text is spoken instead.
Future<TtsResult> synthesizeSpeech({
  required String text,
  required String voice,
  required String speed,
  required String outPath,
}) =>
    speakText(text: text, voice: voice, speed: speed);

/// Voice cloning needs on-device ONNX models; not available in the browser.
Future<TtsResult> cloneVoice({
  required String text,
  required String voice,
  required String speed,
  required String refPath,
  required String outPath,
}) async =>
    const TtsResult(error: 'Voice clone requires the on-device engine.');

Future<void> stopSpeaking() async {
  try {
    html.window.speechSynthesis?.cancel();
  } catch (_) {}
}

Future<bool> hasLanguage(String lang) async => true;

Future<void> openSettings() async {}
