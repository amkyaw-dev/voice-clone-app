import 'downloader_stub.dart'
    if (dart.library.io) 'downloader_io.dart' as impl;

export 'downloader_types.dart';

import 'downloader_types.dart';

/// Real TikTok / YouTube downloader backed by youtube_explode_dart, TikTok's
/// public feed API and FFmpeg for muxing.
class Downloader {
  const Downloader._();

  static bool get isSupported => impl.isSupported;

  static Future<MediaInfo> probe(int platform, String url) =>
      impl.probe(platform, url);

  static Future<DownloadResult> download(
    DownloadRequest request, {
    ProgressCallback? onProgress,
    StatusCallback? onStatus,
  }) =>
      impl.download(request, onProgress: onProgress, onStatus: onStatus);
}
