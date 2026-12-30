import 'downloader_types.dart';

bool get isSupported => false;

Future<MediaInfo> probe(int platform, String url) async =>
    throw const DownloaderException(
        'The downloader runs inside the Android app.');

Future<DownloadResult> download(
  DownloadRequest request, {
  ProgressCallback? onProgress,
  StatusCallback? onStatus,
}) async =>
    throw const DownloaderException(
        'The downloader runs inside the Android app.');
