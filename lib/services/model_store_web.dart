import 'model_specs.dart';

/// Model weights are only downloaded on the native Android app.
Future<bool> isModelPackInstalled(ModelPackSpec spec,
        {String? baseDir}) async =>
    false;

Future<String> modelPackPath(ModelPackSpec spec) async => '';

Future<void> downloadModelPack(
  ModelPackSpec spec, {
  required void Function(double progress) onProgress,
  required bool Function() isCancelled,
  String? baseDir,
}) async {
  throw UnsupportedError(
      'Model weights download is available in the Android app.');
}

Future<void> deleteModelPack(ModelPackSpec spec) async {}
