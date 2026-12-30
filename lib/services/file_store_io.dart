import 'dart:io';

import 'package:path_provider/path_provider.dart';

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
