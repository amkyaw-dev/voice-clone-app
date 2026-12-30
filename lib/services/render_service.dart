import 'render_service_io.dart' if (dart.library.html) 'render_service_web.dart'
    as impl;

/// Outcome of a render call.
class RenderResult {
  const RenderResult({this.path, this.error});

  final String? path;
  final String? error;
  bool get ok => error == null;
}

/// Renders [framePng] (the slide image, portrait) into an MP4 movie at
/// [width]x[height] for [seconds] at [fps]. [audioPath] (optional) is mixed
/// in as the soundtrack (the generated TTS/clone voice).
Future<RenderResult> renderToFile({
  required List<int> framePng,
  required int width,
  required int height,
  required int fps,
  required int seconds,
  String? audioPath,
  required String outPath,
}) =>
    impl.renderToFile(
      framePng: framePng,
      width: width,
      height: height,
      fps: fps,
      seconds: seconds,
      audioPath: audioPath,
      outPath: outPath,
    );