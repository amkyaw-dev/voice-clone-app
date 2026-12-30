import 'ffmpeg_service_io.dart' if (dart.library.html) 'ffmpeg_service_web.dart'
    as impl;

/// FFmpeg (ffmpeg_kit_flutter_new, bundled native libs) wrapper.
class FfmpegService {
  const FfmpegService._();

  static Future<FfmpegResult> run(List<String> arguments) =>
      impl.run(arguments);

  static Future<double?> durationSeconds(String path) =>
      impl.durationSeconds(path);
}

class FfmpegResult {
  const FfmpegResult({required this.ok, this.output});
  final bool ok;
  final String? output;
}
