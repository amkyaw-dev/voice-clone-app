import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:myanmar_voice_studio/services/nara/nara_g2p.dart';
import 'package:myanmar_voice_studio/services/nara/nara_tts.dart';
import 'package:myanmar_voice_studio/services/nara/nara_onnx.dart';

void main() async {
  final NaraLexicon lex = NaraLexicon.parse(
    File('assets/nara/lexicon_exceptions.tsv').readAsStringSync(),
    File('assets/nara/mined_rules.tsv').readAsStringSync(),
  );
  const text = 'မင်္ဂလာပါ။ နေကောင်းရဲ့လား?';
  final chars = naraPhonemize(naraEnglishTokens(naraPrepareNames(naraVerbalize(text)), (w)=>w), lex);
  final v = jsonDecode(File('/tmp/nara/onnx/shoon/voice.json').readAsStringSync()) as Map<String,dynamic>;
  final vocab = (v['vocab'] as Map<String,dynamic>).map((k,val)=>MapEntry(k, val as int));
  final List<int> tokens = chars.split('').map((c)=>vocab[c]).whereType<int>().toList();
  final sites = (v['centers'] as List).cast<int>();
  final styleRows = (v['styles'] as List).map((r)=>(r as List).map((e)=>(e as num).toDouble()).toList()).toList();
  final index = _argmin(sites, tokens.length);
  print('tokens len ${tokens.length} index $index style size ${styleRows[index].length}');
  final style = styleRows[index];
  final Int64List tokenTensor = Int64List(tokens.length + 2)..[0]=0;
  for (int i=0;i<tokens.length;i++){ tokenTensor[i+1]=tokens[i]; }
  tokenTensor[tokens.length+1]=0;
  final Float32List styleData = Float32List.fromList(style);
  final OrtSession enc = OrtSession.open('/tmp/nara/onnx/shoon/encoder.onnx', threads: 1);
  final out = enc.run({
    'tokens': OrtInput.int64(tokenTensor, [1, tokens.length+2]),
    'style': OrtInput.float32(styleData, [1, style.length]),
  }, ['durations','prosody','text']);
  final dur = out['durations']!.int64s!;
  print('durations (${dur.length}): ${dur.take(20).toList()} ... sum ${dur.fold<int>(0,(a,b)=>a+b)}');
  print('prosody shape ${out['prosody']!.shape} len ${out['prosody']!.floats!.length} head ${out['prosody']!.floats!.take(8).toList()}');
  print('text shape ${out['text']!.shape} head ${out['text']!.floats!.first} ');
  enc.dispose();
}

int _argmin(List<int> c, int v) {
  int best=0,bd=(c[0]-v).abs();
  for (int i=1;i<c.length;i++){final d=(c[i]-v).abs(); if(d<bd){bd=d;best=i;}}
  return best;
}
