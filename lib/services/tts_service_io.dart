import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';

import 'ffmpeg_service.dart';
import 'pronunciation.dart';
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

double _rate(String speed) {
  final double parsed = double.tryParse(speed.replaceAll('x', '')) ?? 1.0;
  return parsed.clamp(0.4, 2.0);
}

String _localeFor(String lang) => lang == 'my' ? 'my-MM' : 'en-US';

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
  final String locale = _localeFor(lang);
  final dynamic available = await _tts.isLanguageAvailable(locale);
  if (available == false || available == 0) {
    throw 'TTS language $locale is not installed on this device. '
        'Install Google Speech Services in Settings > Text-to-speech.';
  }
  await _tts.setLanguage(locale);
  await _tts.setSpeechRate(_rate(speed));
  final List<Map<String, String>> voices = await _voicesFor(locale);
  if (voices.isNotEmpty) {
    final int slot = kVoiceOrder.indexOf(voice);
    await _tts.setVoice(voices[(slot < 0 ? 0 : slot) % voices.length]);
  }
}

Future<TtsResult> _synthesizeOne({
  required String text,
  required String lang,
  required String voice,
  required String speed,
  required String outPath,
}) async {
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

/// Joins WAV parts with FFmpeg; the two languages can run at different sample
/// rates, so the parts are re-encoded instead of stream-copied.
Future<bool> _joinParts(List<String> parts, String outPath) async {
  final List<String> args = <String>['-y'];
  for (final String part in parts) {
    args.addAll(<String>['-i', part]);
  }
  final String labels =
      List<String>.generate(parts.length, (int i) => '[$i:a]').join();
  args.addAll(<String>[
    '-filter_complex',
    '${labels}concat=n=${parts.length}:v=0:a=1[out]',
    '-map',
    '[out]',
    outPath,
  ]);
  final FfmpegResult result = await FfmpegService.run(args);
  return result.ok && await File(outPath).exists();
}

Future<TtsResult> synthesizeSpeech({
  required String text,
  required String voice,
  required String speed,
  required String outPath,
}) async {
  final String spoken = speechText(text);
  if (spoken.isEmpty) return const TtsResult(error: 'No text to read.');
  final List<SpeechSegment> segments = speechSegments(spoken);
  final Set<String> langs = segments.map((SpeechSegment s) => s.lang).toSet();

  if (langs.length <= 1) {
    final String lang = langs.isEmpty ? 'en' : langs.first;
    return _synthesizeOne(
      text: spoken,
      lang: lang,
      voice: voice,
      speed: speed,
      outPath: outPath,
    );
  }

  final String dir = File(outPath).parent.path;
  final String stamp = '${DateTime.now().microsecondsSinceEpoch}';
  final List<String> parts = <String>[];
  try {
    for (int i = 0; i < segments.length; i++) {
      final String part = '$dir/.seg_${stamp}_$i.wav';
      final TtsResult res = await _synthesizeOne(
        text: segments[i].text,
        lang: segments[i].lang,
        voice: voice,
        speed: speed,
        outPath: part,
      );
      if (!res.ok) return res;
      parts.add(part);
    }
    if (parts.length == 1) {
      await File(parts.first).rename(outPath);
      return TtsResult(path: outPath);
    }
    if (await _joinParts(parts, outPath)) return TtsResult(path: outPath);
    return const TtsResult(
      error: 'Could not join the Burmese and English audio parts.',
    );
  } catch (e) {
    return TtsResult(error: '$e');
  } finally {
    for (final String part in parts) {
      final File f = File(part);
      if (await f.exists()) await f.delete();
    }
  }
}

Future<TtsResult> speakText({
  required String text,
  required String voice,
  required String speed,
}) async {
  final String spoken = speechText(text);
  if (spoken.isEmpty) return const TtsResult(error: 'No text to read.');
  try {
    await _tts.awaitSpeakCompletion(true);
    for (final SpeechSegment segment in speechSegments(spoken)) {
      await _configure(segment.lang, voice, speed);
      await _tts.speak(segment.text);
    }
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
