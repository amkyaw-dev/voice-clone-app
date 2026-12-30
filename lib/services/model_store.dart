import 'model_specs.dart';
import 'model_store_io.dart' if (dart.library.html) 'model_store_web.dart'
    as impl;

/// Model weight storage and downloads (HuggingFace, resumable, byte-counted).
Future<bool> isModelPackInstalled(ModelPackSpec spec, {String? baseDir}) =>
    impl.isModelPackInstalled(spec, baseDir: baseDir);

Future<String> modelPackPath(ModelPackSpec spec) => impl.modelPackPath(spec);

Future<void> downloadModelPack(
  ModelPackSpec spec, {
  required void Function(double progress) onProgress,
  required bool Function() isCancelled,
  String? baseDir,
}) =>
    impl.downloadModelPack(
      spec,
      onProgress: onProgress,
      isCancelled: isCancelled,
      baseDir: baseDir,
    );

Future<void> deleteModelPack(ModelPackSpec spec) => impl.deleteModelPack(spec);
