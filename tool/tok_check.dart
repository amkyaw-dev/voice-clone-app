import 'dart:io';
import 'dart:convert';
import 'package:myanmar_voice_studio/services/nara/nara_g2p.dart';

void main() {
  final NaraLexicon lex = NaraLexicon.parse(
    File('assets/nara/lexicon_exceptions.tsv').readAsStringSync(),
    File('assets/nara/mined_rules.tsv').readAsStringSync(),
  );
  const text = 'မင်္ဂလာပါ။ နေကောင်းရဲ့လား?';
  final spoken = naraVerbalize(text);
  final chars = naraPhonemize(naraEnglishTokens(naraPrepareNames(spoken), (w)=>w), lex);
  print('chars: $chars');
  final v = jsonDecode(File('/tmp/nara/onnx/shoon/voice.json').readAsStringSync()) as Map<String,dynamic>;
  final vocab = (v['vocab'] as Map<String,dynamic>).map((k,val)=>MapEntry(k, val as int));
  print('tokens: ${chars.split('').map((c)=>vocab[c]).where((x)=>x!=null).toList()}');
  print('prepare: ${naraPrepareNames(spoken)}');
}
