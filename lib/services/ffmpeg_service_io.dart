import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';

import 'ffmpeg_service.dart';

Future<FfmpegResult> run(List<String> arguments) async {
  final session = await FFmpegKit.executeWithArguments(arguments);
  final ReturnCode? code = await session.getReturnCode();
  final String? output = await session.getOutput();
  return FfmpegResult(ok: ReturnCode.isSuccess(code), output: output);
}

Future<double?> durationSeconds(String path) async {
  final session = await FFprobeKit.getMediaInformation(path);
  final info = await session.getMediaInformation();
  final String? duration = info?.getDuration();
  return double.tryParse(duration ?? '');
}
