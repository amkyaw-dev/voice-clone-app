/// End-to-end on-device ASR smoke check (desktop, io build).
///
/// Usage:
///   ORT_LIBRARY_PATH=/path/to/libonnxruntime.so \
///     dart run tool/asr_check.dart /tmp/asr_pack /tmp/omni/sample16.wav
import 'dart:io';

import 'package:myanmar_voice_studio/services/asr_service.dart';

Future<void> main(List<String> args) async {
  final File modelDir = File(args[0]);
  final File wav = File(args[1]);
  final String text = await transcribeWav(
    modelDir: modelDir.path,
    wavBytes: await wav.readAsBytes(),
  );
  stdout.writeln('TRANSCRIPT> $text');
}