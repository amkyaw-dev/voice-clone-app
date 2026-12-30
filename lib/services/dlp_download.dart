import 'dlp_download_io.dart' if (dart.library.html) 'dlp_download_web.dart'
    as impl;

/// Downloads [link] through the DLP worker into the app's output folder.
Future<String> dlpDownload(
  String link, {
  required String fileName,
  void Function(double progress)? onProgress,
}) =>
    impl.dlpDownload(link, fileName: fileName, onProgress: onProgress);
