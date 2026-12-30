import 'dart:io';
import 'dart:typed_data';

import 'package:english_phonemizer/english_phonemizer.dart' as en;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'model_specs.dart';
import 'model_store.dart';
import 'nara/nara_dsp.dart';
import 'nara/nara_g2p.dart';
import 'nara/nara_openvoice.dart';
import 'nara/nara_tts.dart';
import 'pronunciation.dart';
import 'tts_service.dart';

const MethodChannel _system = MethodChannel('amkyaw/system');

/// Voice chip -> downloadable Nara Mini v1 pack id. The Myanmar TTS voice
/// chips (Pa Pa, Oo Chit, Pan Pan) are backed by the closest Nara voices so
/// that every picker produces real speech on-device.
const Map<String, String> _voicePack = <String, String>{
  'Pa Pa': 'nara_shoon',
  'Oo Chit': 'nara_thazin',
  'Pan Pan': 'nara_ko_banyar',
  'Shoon': 'nara_shoon',
  'Thazin': 'nara_thazin',
  'Ko Banyar': 'nara_ko_banyar',
  'Htet Myat': 'nara_htet_myat',
};

NaraLexicon? _lexicon;
en.EnglishPhonemizer? _englishPhonemizer;

Future<NaraLexicon> _loadLexicon() async {
  final NaraLexicon? cached = _lexicon;
  if (cached != null) return cached;
  final String lexTsv =
      await rootBundle.loadString('assets/nara/lexicon_exceptions.tsv');
  final String minedTsv =
      await rootBundle.loadString('assets/nara/mined_rules.tsv');
  final NaraLexicon lex = NaraLexicon.parse(lexTsv, minedTsv);
  _lexicon = lex;
  return lex;
}

Future<String Function(String)> _englishG2P() async {
  final en.EnglishPhonemizer? cached = _englishPhonemizer;
  if (cached != null) return (String latin) => cached(latin).phonemes;
  Future<Uint8List> read(String name) async {
    final ByteData data = await rootBundle
        .load('packages/english_phonemizer/data/$name');
    return Uint8List.sublistView(data);
  }

  final en.PhonemizerData data = (
    gold: await read('gold.txt'),
    silver: await read('silver.txt'),
    cmu: await read('cmu.txt'),
    tagger: await read('tagger.bin'),
    speller: await read('speller.bin'),
  );
  final en.EnglishPhonemizer phonemizer = en.EnglishPhonemizer(data);
  _englishPhonemizer = phonemizer;
  return (String latin) => phonemizer(latin).phonemes;
}

/// The pack folder when [voice]'s Nara weights are installed, else null.
Future<String?> _installedNaraDir(String voice) async {
  final String? packId = _voicePack[voice];
  if (packId == null) return null;
  final ModelPackSpec? spec = kModelPackSpecs[packId];
  if (spec == null) return null;
  if (!await isModelPackInstalled(spec)) return null;
  return modelPackPath(spec);
}

String _missingModelMessage(String voice) =>
    '$voice (Nara Mini v1) model ကို မထည့်ရသေးပါ။ Models မှာ '
    'Download လုပ်ပြီးမှ အသံထုတ်ပါ။';

Future<TtsResult> synthesizeSpeech({
  required String text,
  required String voice,
  required String speed,
  required String outPath,
}) async {
  final String spoken = speechText(text);
  if (spoken.isEmpty) return const TtsResult(error: 'No text to read.');
  final String? dir = await _installedNaraDir(voice);
  if (dir == null) {
    return TtsResult(error: _missingModelMessage(voice), missingModel: true);
  }
  try {
    final NaraLexicon lex = await _loadLexicon();
    final String Function(String) english = await _englishG2P();
    await naraSynthesizeToFile(
      modelDir: dir,
      voiceId: _voicePack[voice] ?? voice,
      text: spoken,
      lexicon: lex,
      englishG2P: english,
      outPath: outPath,
    );
    if (File(outPath).existsSync() && File(outPath).lengthSync() > 0) {
      return TtsResult(path: outPath);
    }
    return const TtsResult(error: 'On-device TTS did not write an audio file.');
  } catch (e) {
    return TtsResult(error: '$e');
  }
}

/// Preview without keeping a file: synthesises into a temp WAV (path in the
/// result) so the caller can play it.
Future<TtsResult> speakText({
  required String text,
  required String voice,
  required String speed,
}) async {
  final Directory tmp = await getTemporaryDirectory();
  final String out = '${tmp.path}/preview_${DateTime.now().microsecondsSinceEpoch}.wav';
  return synthesizeSpeech(
    text: text,
    voice: voice,
    speed: speed,
    outPath: out,
  );
}

/// Voice-clone implementation: speak [text] with the on-device Nara voice,
/// then re-sing that speech in the reference clip's voice via the OpenVoice
/// ONNX converter (tone-clone model + tone-color extract model).
Future<TtsResult> cloneVoice({
  required String text,
  required String voice,
  required String speed,
  required String refPath,
  required String outPath,
}) async {
  const String packId = 'openvoice';
  final ModelPackSpec? ovSpec = kModelPackSpecs[packId];
  if (ovSpec == null) return const TtsResult(error: 'OpenVoice pack missing');
  if (!await isModelPackInstalled(ovSpec)) {
    return const TtsResult(
      error: 'OpenVoice (Voice Clone) model ကို မထည့်ရသေးပါ။ '
          'Models မှာ Download လုပ်ပါ။',
      missingModel: true,
    );
  }
  final String spoken = speechText(text);
  if (spoken.isEmpty) return const TtsResult(error: 'No text to read.');
  final String? naraDir = await _installedNaraDir(voice);
  if (naraDir == null) {
    return TtsResult(
      error: _missingModelMessage(voice),
      missingModel: true,
    );
  }
  if (!File(refPath).existsSync()) {
    return const TtsResult(error: 'Reference audio ဖိုင်မရှိပါ။');
  }
  try {
    final Directory tmp = await getTemporaryDirectory();
    final String sourcePath =
        '${tmp.path}/clone_src_${DateTime.now().microsecondsSinceEpoch}.wav';
    final NaraLexicon lex = await _loadLexicon();
    final String Function(String) english = await _englishG2P();
    await naraSynthesizeToFile(
      modelDir: naraDir,
      voiceId: _voicePack[voice] ?? voice,
      text: spoken,
      lexicon: lex,
      englishG2P: english,
      outPath: sourcePath,
    );
    if (!File(sourcePath).existsSync() || File(sourcePath).lengthSync() == 0) {
      return const TtsResult(error: 'Nara TTS did not produce the source audio.');
    }
    final (samples: Float32List src, rate: int srcRate) =
        decodeWav16(File(sourcePath).readAsBytesSync());
    final (samples: Float32List ref, rate: int refRate) =
        decodeWav16(File(refPath).readAsBytesSync());
    final String packDir = await modelPackPath(ovSpec);
    final Uint8List wav = await openVoiceCloneWav(
      extractModelPath: '$packDir/tone_color_extract_model.onnx',
      cloneModelPath: '$packDir/tone_clone_model.onnx',
      sourceAudio: src,
      sourceRate: srcRate,
      refAudio: ref,
      refRate: refRate,
    );
    await File(outPath).writeAsBytes(wav, flush: true);
    if (File(outPath).lengthSync() > 0) return TtsResult(path: outPath);
    return const TtsResult(error: 'Voice clone did not write an audio file.');
  } catch (e) {
    return TtsResult(error: '$e');
  }
}

Future<void> stopSpeaking() async {}

Future<bool> hasLanguage(String lang) async {
  // On-device TTS does not use Android's system voices any more.
  return true;
}

Future<void> openSettings() async {
  try {
    await _system.invokeMethod<void>('ttsSettings');
  } catch (_) {}
}
