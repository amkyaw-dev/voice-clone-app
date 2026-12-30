// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:html' as html;

import 'upload_model.dart';

Future<PickedText?> pickTextFile(List<String> extensions) async {
  final html.FileUploadInputElement input = html.FileUploadInputElement()
    ..accept = extensions.map((String e) => '.$e').join(',');
  input.click();

  final Completer<PickedText?> completer = Completer<PickedText?>();
  input.onChange.first.then((_) async {
    final List<html.File>? files = input.files;
    if (files == null || files.isEmpty) {
      completer.complete(null);
      return;
    }
    final html.File file = files.first;
    final html.FileReader reader = html.FileReader();
    reader.onLoad.first.then((_) {
      completer.complete(
        PickedText(name: file.name, content: (reader.result as String?) ?? ''),
      );
    });
    reader.onError.first.then((_) => completer.complete(null));
    reader.readAsText(file);
  });
  return completer.future;
}
