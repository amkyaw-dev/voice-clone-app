import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/services/model_specs.dart';
import 'package:myanmar_voice_studio/state.dart';

void main() {
  test('nara packs keep the onnx/<voice> folder as their model dir', () {
    expect(kModelPackSpecs['nara_shoon']!.modelSubdir, 'onnx/shoon');
    expect(kModelPackSpecs['nara_thazin']!.modelSubdir, 'onnx/thazin');
    expect(kModelPackSpecs['nara_ko_banyar']!.modelSubdir, 'onnx/ko-banyar');
    expect(kModelPackSpecs['nara_htet_myat']!.modelSubdir, 'onnx/htet-myat');
  });

  test('openvoice files sit at the pack root', () {
    expect(kModelPackSpecs['openvoice']!.modelSubdir, '');
  });

  test('every TTS voice maps to a pack that has model weights', () {
    for (final String voice in kVoicePackIds.keys) {
      final ModelPackSpec? spec = kModelPackSpecs[kVoicePackIds[voice]];
      expect(spec, isNotNull, reason: voice);
      expect(spec!.files.any((ModelFileSpec f) => f.target.endsWith('.onnx')),
          isTrue,
          reason: voice);
    }
  });

  test('models list names the Myanmar TTS voices', () {
    final List<String> titles =
        kModelPacks.map((ModelPack p) => p.title).toList();
    expect(titles, contains('Myanmar TTS · Pa Pa'));
    expect(titles, contains('Myanmar TTS · Oo Chit'));
    expect(titles, contains('Myanmar TTS · Pan Pan'));
    expect(titles, contains('OpenVoice · Tone Converter'));
  });
}
