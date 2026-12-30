import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';

import 'tts_service.dart';

final FlutterTts _tts = FlutterTts();

/// Voice chips shown in the UI, mapped onto the device engine's real voices.
const List<String> kVoiceOrder = <String>[
  'Shoon',
  'Thazin',
  'Ko Banyar',
  'Htet Myat',
  'Default',
];

bool _isBurmese(String text) {
  for (final int rune in text.runes) {
    if (rune >= 0x1000 && rune <= 0x109F) return true;
  }
  return false;
}

double _rate(String speed) {
  final double parsed = double.tryParse(speed.replaceAll('x', '')) ?? 1.0;
  return parsed.clamp(0.4, 2.0);
}

Future<List<Map<String, String>>> _voicesFor(String lang) async {
  try {
    final dynamic raw = await _tts.getVoices;
    if (raw is! List) return const <Map<String, String>>[];
    final String prefix = lang.substring(0, 2).toLowerCase();
    final List<Map<String, String>> matches = <Map<String, String>>[];
    for (final dynamic entry in raw) {
      if (entry is! Map) continue;
      final Map<String, String> voice = entry.map(
        (Object? k, Object? v) => MapEntry<String, String>('$k', '$v'),
      );
      final String locale =
          (voice['locale'] ?? voice['language'] ?? '').toLowerCase();
      if (locale.startsWith(prefix)) matches.add(voice);
    }
    matches.sort((Map<String, String> a, Map<String, String> b) =>
        '${a['name']}'.compareTo('${b['name']}'));
    return matches;
  } catch (_) {
    return const <Map<String, String>>[];
  }
}

Future<void> _configure(String lang, String voice, String speed) async {
  final dynamic available = await _tts.isLanguageAvailable(lang);
  if (available == false || available == 0) {
    throw 'TTS language $lang is not installed on this device. '
        'Install Google Speech Services in Settings > Text-to-speech.';
  }
  await _tts.setLanguage(lang);
  await _tts.setSpeechRate(_rate(speed));
  final List<Map<String, String>> voices = await _voicesFor(lang);
  if (voices.isNotEmpty) {
    final int slot = kVoiceOrder.indexOf(voice);
    await _tts.setVoice(voices[(slot < 0 ? 0 : slot) % voices.length]);
  }
}

String _langFor(String text) => _isBurmese(text) ? 'my-MM' : 'en-US';

Future<TtsResult> synthesizeSpeech({
  required String text,
  required String voice,
  required String speed,
  required String outPath,
}) async {
  final String lang = _langFor(text);
  try {
    await _configure(lang, voice, speed);
    final File out = File(outPath);
    if (await out.exists()) await out.delete();
    await _tts.awaitSynthCompletion(true);
    final dynamic res = await _tts.synthesizeToFile(text, outPath, true);
    if (res == 1 && await out.exists() && await out.length() > 0) {
      return TtsResult(path: outPath);
    }
    return const TtsResult(
      error: 'Device TTS could not write the audio file. '
          'Check Settings > Text-to-speech on the phone.',
    );
  } catch (e) {
    return TtsResult(error: '$e');
  }
}

Future<TtsResult> speakText({
  required String text,
  required String voice,
  required String speed,
}) async {
  final String lang = _langFor(text);
  try {
    await _configure(lang, voice, speed);
    await _tts.speak(text);
    return const TtsResult(spoken: true);
  } catch (e) {
    return TtsResult(error: '$e');
  }
}

Future<void> stopSpeaking() async {
  try {
    await _tts.stop();
  } catch (_) {}
}
