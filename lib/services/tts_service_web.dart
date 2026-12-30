// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

import 'tts_service.dart';

bool _isBurmese(String text) {
  for (final int rune in text.runes) {
    if (rune >= 0x1000 && rune <= 0x109F) return true;
  }
  return false;
}

double _rate(String speed) =>
    (double.tryParse(speed.replaceAll('x', '')) ?? 1.0).clamp(0.4, 2.0);

Future<TtsResult> speakText({
  required String text,
  required String voice,
  required String speed,
}) async {
  try {
    final html.SpeechSynthesis? synth = html.window.speechSynthesis;
    if (synth == null) return const TtsResult(error: 'No speech engine');
    synth.cancel();
    final html.SpeechSynthesisUtterance utterance =
        html.SpeechSynthesisUtterance(text);
    utterance.lang = _isBurmese(text) ? 'my-MM' : 'en-US';
    utterance.rate = _rate(speed);
    synth.speak(utterance);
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

Future<void> stopSpeaking() async {
  try {
    html.window.speechSynthesis?.cancel();
  } catch (_) {}
}
