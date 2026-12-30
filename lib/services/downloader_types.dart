typedef ProgressCallback = void Function(double progress);
typedef StatusCallback = void Function(String status);

/// Shared models for the TikTok / YouTube downloader.
class MediaInfo {
  const MediaInfo({
    required this.platform,
    required this.id,
    required this.title,
    required this.author,
    required this.duration,
    required this.thumbnailUrl,
    required this.webpageUrl,
  });

  final int platform; // 0 TikTok, 1 YouTube
  final String id;
  final String title;
  final String author;
  final Duration duration;
  final String thumbnailUrl;
  final String webpageUrl;

  String get platformName => platform == 0 ? 'TikTok' : 'YouTube';
}

class DownloadRequest {
  const DownloadRequest({
    required this.platform,
    required this.url,
    required this.resolution,
    required this.container,
  });

  final int platform; // 0 TikTok, 1 YouTube
  final String url;
  final String resolution; // 720p / 1080p / 480p / Audio only
  final String container; // MP4 / MP3 / SRT / TXT
}

class DownloadResult {
  const DownloadResult({
    required this.filePath,
    required this.title,
    required this.author,
    this.subtitlePath,
    this.captionLanguage,
    this.note,
  });

  final String filePath;
  final String title;
  final String author;
  final String? subtitlePath;
  final String? captionLanguage;
  final String? note;
}

class DownloaderException implements Exception {
  const DownloaderException(this.message);
  final String message;

  @override
  String toString() => message;
}
