import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'file_store.dart';

Future<String> outputDirectory() async {
  Directory base;
  try {
    base = (await getExternalStorageDirectory()) ??
        await getApplicationDocumentsDirectory();
  } catch (_) {
    base = await getApplicationDocumentsDirectory();
  }
  final Directory dir = Directory('${base.path}/AmkyawAIStudio');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir.path;
}

/// Files in the output folder, newest first (sub-folders are skipped).
Future<List<OutputFile>> listOutputs() async {
  final String dir = await outputDirectory();
  final Directory root = Directory(dir);
  if (!await root.exists()) return const <OutputFile>[];
  final List<OutputFile> files = <OutputFile>[];
  await for (final FileSystemEntity entity in root.list(followLinks: false)) {
    if (entity is! File) continue;
    final FileStat stat = await entity.stat();
    files.add(OutputFile(
      name: entity.uri.pathSegments.last,
      path: entity.path,
      bytes: stat.size,
      modified: stat.modified,
    ));
  }
  files.sort((OutputFile a, OutputFile b) => b.modified.compareTo(a.modified));
  return files;
}

Future<void> deleteOutput(String path) async {
  final File file = File(path);
  if (await file.exists()) await file.delete();
}
