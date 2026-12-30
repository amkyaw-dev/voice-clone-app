import 'dart:io';

import 'package:http/http.dart' as http;

import 'file_store.dart';
import 'model_specs.dart';

Future<String> modelPackPath(ModelPackSpec spec) async =>
    '${await outputDirectory()}/models/${spec.id}';

Future<File> _targetFile(
        ModelPackSpec spec, ModelFileSpec file, String root) async =>
    File('$root/${file.target}');

Future<bool> isModelPackInstalled(ModelPackSpec spec, {String? baseDir}) async {
  final String root = baseDir ?? await modelPackPath(spec);
  for (final ModelFileSpec file in spec.files) {
    final File target = await _targetFile(spec, file, root);
    if (!await target.exists()) return false;
    if (await target.length() != file.bytes) return false;
  }
  return true;
}

/// Streams every file of the pack, resuming `.part` files with HTTP Range.
Future<void> downloadModelPack(
  ModelPackSpec spec, {
  required void Function(double progress) onProgress,
  required bool Function() isCancelled,
  String? baseDir,
}) async {
  final String root = baseDir ?? await modelPackPath(spec);
  final int total = spec.totalBytes;
  int done = 0;
  final http.Client client = http.Client();
  try {
    for (final ModelFileSpec file in spec.files) {
      if (isCancelled()) return;
      final File target = await _targetFile(spec, file, root);
      await target.parent.create(recursive: true);
      if (await target.exists() && await target.length() == file.bytes) {
        done += file.bytes;
        onProgress(done / total);
        continue;
      }
      final File part = File('${target.path}.part');
      int have = await part.exists() ? await part.length() : 0;
      if (have > file.bytes) {
        await part.delete();
        have = 0;
      }
      final http.Request request =
          http.Request('GET', Uri.parse(file.urlFor(spec.repo)));
      if (have > 0) request.headers['Range'] = 'bytes=$have-';
      final http.StreamedResponse response = await client.send(request);
      if (response.statusCode != 200 && response.statusCode != 206) {
        throw HttpException(
            'HTTP ${response.statusCode} for ${file.remotePath}');
      }
      if (response.statusCode == 200) have = 0;
      done += have;
      final IOSink sink = part.openWrite(
        mode: have > 0 ? FileMode.append : FileMode.write,
      );
      try {
        await for (final List<int> chunk in response.stream) {
          if (isCancelled()) return;
          sink.add(chunk);
          done += chunk.length;
          onProgress(done / total);
        }
      } finally {
        await sink.flush();
        await sink.close();
      }
      if (await part.length() != file.bytes) {
        throw HttpException('Incomplete download for ${file.remotePath}');
      }
      await part.rename(target.path);
    }
  } finally {
    client.close();
  }
}

Future<void> deleteModelPack(ModelPackSpec spec) async {
  final Directory dir = Directory(await modelPackPath(spec));
  if (await dir.exists()) await dir.delete(recursive: true);
}
