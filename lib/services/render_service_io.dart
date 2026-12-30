import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'ffmpeg_service.dart';
import 'render_service.dart';

/// Draws [framePng] for [seconds] at [fps] and mixes in [audioPath], then
/// encodes a portrait MP4 with the on-device FFmpeg.
Future<RenderResult> renderToFile({
  required List<int> framePng,
  required int width,
  required int height,
  required int fps,
  required int seconds,
  String? audioPath,
  required String outPath,
}) async {
  try {
    final Directory tmp = await getTemporaryDirectory();
    final String frameFile = '${tmp.path}/render_${DateTime.now().millisecondsSinceEpoch}.png';
    File(frameFile).writeAsBytesSync(framePng);
    final String filter =
        'scale=$width:$height:force_original_aspect_ratio=decrease,'
        'pad=$width:$height:(ow-iw)/2:(oh-ih)/2,setsar=1,format=yuv420p';
    final List<String> args = <String>[
      '-y',
      '-loglevel', 'error',
      '-loop', '1',
      '-framerate', '$fps',
      '-i', frameFile,
    ];
    final bool hasAudio = audioPath != null && File(audioPath).existsSync();
    if (hasAudio) args.addAll(<String>['-i', audioPath]);
    args.addAll(<String>[
      '-t', '$seconds',
      '-vf', filter,
      '-r', '$fps',
      '-c:v', 'libx264',
      '-preset', 'veryfast',
      '-pix_fmt', 'yuv420p',
    ]);
    args.addAll(hasAudio
        ? <String>['-c:a', 'aac', '-b:a', '160k', '-shortest']
        : <String>['-an']);
    args.add(outPath);
    final FfmpegResult res = await FfmpegService.run(args);
    if (!res.ok) {
      return RenderResult(
          error: 'FFmpeg render failed:\n${res.output ?? ''}');
    }
    if (!await File(outPath).existsSync() || await File(outPath).lengthSync() == 0) {
      return const RenderResult(error: 'Renderer did not write an MP4 file.');
    }
    return RenderResult(path: outPath);
  } catch (e) {
    return RenderResult(error: '$e');
  }
}