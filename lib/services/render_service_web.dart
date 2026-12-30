import 'render_service.dart';

/// The browser build cannot run the on-device FFmpeg renderer.
Future<RenderResult> renderToFile({
  required List<int> framePng,
  required int width,
  required int height,
  required int fps,
  required int seconds,
  String? audioPath,
  required String outPath,
}) async =>
    const RenderResult(
        error: 'HTML → MP4 is not available in the browser build.');