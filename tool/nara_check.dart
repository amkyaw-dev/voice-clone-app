import 'dart:io';

import 'package:myanmar_voice_studio/services/nara/nara_g2p.dart';
import 'package:myanmar_voice_studio/services/nara/nara_tts.dart';

Future<void> main() async {
  final NaraLexicon lex = NaraLexicon.parse(
    File('assets/nara/lexicon_exceptions.tsv').readAsStringSync(),
    File('assets/nara/mined_rules.tsv').readAsStringSync(),
  );
  const String text = 'မင်္ဂလာပါ။ နေကောင်းရဲ့လား?';
  await naraSynthesizeToFile(
    modelDir: '/tmp/nara/onnx/shoon',
    voiceId: 'shoon',
    text: text,
    lexicon: lex,
    englishG2P: (String w) => w,
    outPath: '/tmp/dart_speech.wav',
  );
  final File f = File('/tmp/dart_speech.wav');
  print('dart wav bytes: ${f.lengthSync()}');
}
