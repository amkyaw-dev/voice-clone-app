import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/services/model_specs.dart';
import 'package:myanmar_voice_studio/services/model_store.dart';

void main() {
  test('downloads the full nara_shoon pack', () async {
    final ModelPackSpec spec = kModelPackSpecs['nara_shoon']!;
    final List<double> progress = <double>[];
    await downloadModelPack(spec,
        onProgress: progress.add, isCancelled: () => false, baseDir: '/tmp/packfull');
    final bool ok = await isModelPackInstalled(spec, baseDir: '/tmp/packfull');
    print('progress ${progress.length} last=${progress.last} installed=$ok');
    expect(ok, isTrue);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
