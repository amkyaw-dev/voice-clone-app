import 'dlp_download_io.dart' if (dart.library.html) 'dlp_download_web.dart'
    as impl;

/// Streams a worker download URL (`/api/download?...`) into the app's output
/// folder — the file is fetched and downloaded by the Telegram bot/worker.
Future<String> dlpDownload(
  String url, {
  required String fileName,
  void Function(double progress)? onProgress,
}) =>
    impl.dlpDownload(url, fileName: fileName, onProgress: onProgress);
