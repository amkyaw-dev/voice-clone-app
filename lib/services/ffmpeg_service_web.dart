import 'ffmpeg_service.dart';

Future<FfmpegResult> run(List<String> arguments) async => const FfmpegResult(
    ok: false, output: 'FFmpeg is available in the Android app.');

Future<double?> durationSeconds(String path) async => null;
