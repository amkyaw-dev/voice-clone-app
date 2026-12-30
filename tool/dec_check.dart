import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:myanmar_voice_studio/services/nara/nara_g2p.dart';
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
  final prosody = out['prosody']!.floats!;
  final textEnc = out['text']!.floats!;
  final total = dur.fold<int>(0,(a,b)=>a+b);
  print('total dur $total');
  final prosodyExp = _repeat(prosody, 640, dur.length, dur);
  final textExp = _repeat(textEnc, 512, dur.length, dur);
  print('prosodyExp len ${prosodyExp.length} textExp len ${textExp.length}');
  print('pi[0] head: ${prosodyExp.take(5).toList()}');
  print('ti[0] head: ${textExp.take(5).toList()}');
  enc.dispose();
  final OrtSession dec = OrtSession.open('/tmp/nara/onnx/shoon/decoder.onnx', threads: 1);
  final dout = dec.run({
    'prosody': OrtInput.float32(prosodyExp, [1,640,total]),
    'text': OrtInput.float32(textExp, [1,512,total]),
    'style': OrtInput.float32(styleData, [1,style.length]),
  }, ['audio']);
  final audio = dout['audio']!.floats!;
  print('audio len ${audio.length} head ${audio.take(8).toList()} sum ${audio.fold<double>(0,(a,b)=>a+b)}');
  File('/tmp/dur_dart.bin').writeAsBytesSync(Int64List.fromList(dur).buffer.asUint8List());
  final ByteData piB = ByteData.sublistView(prosodyExp);
  final ByteData tiB = ByteData.sublistView(textExp);
  final ByteData auB = ByteData.sublistView(audio);
  File('/tmp/pi_dart.bin').writeAsBytesSync(piB.buffer.asUint8List(piB.offsetInBytes, prosodyExp.lengthInBytes));
  File('/tmp/ti_dart.bin').writeAsBytesSync(tiB.buffer.asUint8List(tiB.offsetInBytes, textExp.lengthInBytes));
  File('/tmp/au_dart.bin').writeAsBytesSync(auB.buffer.asUint8List(auB.offsetInBytes, audio.lengthInBytes));
  dec.dispose();
}

Float32List _repeat(Float32List src, int width, int n, List<int> reps) {
  int total = 0; for (final r in reps) total += r;
  final out = Float32List(width*total);
  int dst = 0;
  for (int i=0;i<n;i++) {
    final int rep = reps[i];
    for (int r=0;r<rep;r++) {
      final int db = (dst++)*width;
      final int sb = i*width;
      for (int c=0;c<width;c++) out[db+c]=src[sb+c];
    }
  }
  return out;
}
int _argmin(List<int> c, int v) {
  int best=0,bd=(c[0]-v).abs();
  for (int i=1;i<c.length;i++){final d=(c[i]-v).abs(); if(d<bd){bd=d;best=i;}}
  return best;
}
