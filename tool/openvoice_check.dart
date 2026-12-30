import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:myanmar_voice_studio/services/nara/nara_dsp.dart';
import 'package:myanmar_voice_studio/services/nara/nara_onnx.dart';
import 'package:myanmar_voice_studio/services/nara/nara_openvoice.dart';

void main() async {
  final sourceBytes = File('/tmp/dart_speech.wav').readAsBytesSync();
  final src = decodeWav16(sourceBytes);
  final ref = decodeWav16(sourceBytes); // identity: source == reference
  // dump the Dart magnitude + style for cross-check
  final Float32List src220x = resampleLinear(src.samples, src.rate, 22050);
  final Float32List mag = stftMagnitude(normalizeLevel(Float32List.fromList(src220x)), nfft: 1024, hop: 256);
  File('/tmp/dart_mag.bin').writeAsBytesSync(mag.buffer.asUint8List());
  {
    final es = OrtSession.open('/tmp/ovonnx/tone_color_extract_model.onnx', threads: 1);
    final so = es.run({'input': OrtInput.float32(mag, [1, 167, 513])}, ['632']);
    final Float32List st = so['632']!.floats!;
    File('/tmp/dart_style.bin').writeAsBytesSync(st.buffer.asUint8List());
    print('style head ${st.take(6).toList()} norm ${st.fold<double>(0,(a,b)=>b.abs()>a?b.abs():a)}');
    es.dispose();
  }
  final t0 = DateTime.now();
  final wav = await openVoiceCloneWav(
    extractModelPath: '/tmp/ovonnx/tone_color_extract_model.onnx',
    cloneModelPath: '/tmp/ovonnx/tone_clone_model.onnx',
    sourceAudio: src.samples,
    sourceRate: src.rate,
    refAudio: ref.samples,
    refRate: ref.rate,
    tau: 0.3,
  );
  File('/tmp/dart_clone.wav').writeAsBytesSync(wav);
  final out = decodeWav16(wav);
  final elapsed = DateTime.now().difference(t0).inMilliseconds;
  print('clone wav bytes: ${wav.length} samples ${out.samples.length} rate ${out.rate}');
  print('max ${out.samples.fold<double>(0,(a,b)=>b.abs()>a?b.abs():a).toStringAsFixed(4)} ms $elapsed');
  // correlation with source raw for identity clue
  final src220 = resampleLinear(src.samples, src.rate, 22050);
  final n = out.samples.length < src220.length ? out.samples.length : src220.length;
  double muA=0,muB=0; for(int i=0;i<n;i++){muA+=out.samples[i];muB+=src220[i];} muA/=n;muB/=n;
  double num=0,dA=0,dB=0; for(int i=0;i<n;i++){final a=out.samples[i]-muA,b=src220[i]-muB; num+=a*b;dA+=a*a;dB+=b*b;}
  print('corr ${(num/(math.sqrt(dA)*math.sqrt(dB))).toStringAsFixed(3)}');
}
