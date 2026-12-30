import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'downloader_types.dart';
import 'file_store.dart';
import 'subtitles.dart';

/// Android downloader: everything (YouTube + TikTok) runs through yt-dlp via
/// the bundled youtubedl-android engine. FFmpeg (bundled with yt-dlp) muxes
/// and converts, yt-dlp writes `.srt` subtitles with `--convert-subs srt`.
bool get isSupported => true;

const MethodChannel _channel = MethodChannel('amkyaw/ytdlp');

ProgressCallback? _onProgress;
StatusCallback? _onStatus;

void _ensureProgressHandler() {
  _channel.setMethodCallHandler((MethodCall call) async {
    if (call.method == 'progress') {
      final Map<Object?, Object?> map =
          (call.arguments as Map<Object?, Object?>?) ?? <Object?, Object?>{};
      final double progress = (map['progress'] as num?)?.toDouble() ?? 0;
      _onProgress?.call(progress.clamp(0.0, 1.0));
      final int eta = (map['eta'] as num?)?.toInt() ?? 0;
      if (eta > 0) {
        _onStatus?.call('Downloading… ${_formatEta(eta)} left');
      }
    }
    return null;
  });
}

Future<MediaInfo> probe(int platform, String url) async {
  final String trimmed = url.trim();
  if (trimmed.isEmpty) {
    throw const DownloaderException('Paste a video link first.');
  }
  try {
    final String json =
        await _channel.invokeMethod<String>('info', <String, Object>{
              'url': trimmed,
            }) ??
            '';
    if (json.isEmpty) {
      throw const DownloaderException('yt-dlp returned no video info.');
    }
    final Map<String, dynamic> info =
        (jsonDecode(json) as Map).cast<String, dynamic>();
    return MediaInfo(
      platform: platform,
      id: '${info['id'] ?? ''}',
      title: '${info['title'] ?? 'Untitled'}',
      author: '${info['uploader'] ?? info['channel'] ?? info['creator'] ?? ''}',
      duration: Duration(
        seconds: (info['duration'] as num?)?.round() ??
            (info['duration_string'] != null
                ? _hmsToSeconds('${info['duration_string']}')
                : 0),
      ),
      thumbnailUrl: '${info['thumbnail'] ?? ''}',
      webpageUrl: '${info['webpage_url'] ?? trimmed}',
    );
  } on PlatformException catch (e) {
    throw DownloaderException(_readable(e));
  } on DownloaderException {
    rethrow;
  } on Exception catch (e) {
    throw DownloaderException(_readable(e));
  }
}

Future<DownloadResult> download(
  DownloadRequest request, {
  ProgressCallback? onProgress,
  StatusCallback? onStatus,
}) async {
  final String url = request.url.trim();
  if (url.isEmpty) {
    throw const DownloaderException('Paste a video link first.');
  }

  final bool subtitleOnly =
      request.container == 'SRT' || request.container == 'TXT';
  final bool audioOnly = !subtitleOnly &&
      (request.container == 'MP3' || request.resolution == 'Audio only');

  final String format;
  String? audioFormat;
  if (audioOnly) {
    format = 'bestaudio/best';
    audioFormat = 'mp3';
  } else if (subtitleOnly) {
    format = 'best';
  } else {
    final int height =
        int.tryParse(request.resolution.replaceAll('p', '')) ?? 720;
    format = 'bv*[height<=$height][ext=mp4]+ba[ext=m4a]'
        '/bv*[height<=$height]+ba'
        '/b[height<=$height]/b';
  }

  _onProgress = onProgress;
  _onStatus = onStatus;
  _ensureProgressHandler();
  onProgress?.call(0);

  try {
    onStatus?.call('Starting yt-dlp…');
    await _channel.invokeMethod<String>('init');

    final String outDir = await outputDirectory();
    final String taskId = 'amkyaw-${DateTime.now().millisecondsSinceEpoch}';
    onStatus?.call(subtitleOnly ? 'Fetching subtitles…' : 'Downloading…');

    final Map<Object?, Object?> raw =
        await _channel.invokeMethod<Map<Object?, Object?>>(
              'download',
              <String, Object?>{
                'url': url,
                'outputDir': outDir,
                'taskId': taskId,
                'format': format,
                'audioFormat': audioFormat,
                'subtitleOnly': subtitleOnly,
                'subtitles': !audioOnly,
                'subtitleLangs': 'my,en.*',
              },
            ) ??
            <Object?, Object?>{};

    final String? path = raw['path'] as String?;
    final List<String> subs =
        ((raw['subtitles'] as List<Object?>?) ?? <Object?>[])
            .map((Object? e) => '$e')
            .where((String p) => p.toLowerCase().endsWith('.srt'))
            .toList();

    final String title =
        _baseName(path ?? (subs.isNotEmpty ? subs.first : 'media'));
    final String? subtitlePath = _pickSubtitle(subs);

    if (subtitleOnly) {
      if (subtitlePath == null) {
        throw const DownloaderException(
            'This video has no subtitle track for yt-dlp.');
      }
      if (request.container == 'TXT') {
        final String srt = await File(subtitlePath).readAsString();
        final File txt = File(
          '${subtitlePath.substring(0, subtitlePath.length - 4)}.txt',
        );
        await txt.writeAsString(srtToPlainText(srt), flush: true);
        onProgress?.call(1);
        return DownloadResult(
          filePath: txt.path,
          title: title,
          author: '',
          subtitlePath: txt.path,
          note: 'Subtitle saved as .txt',
        );
      }
      onProgress?.call(1);
      return DownloadResult(
        filePath: subtitlePath,
        title: title,
        author: '',
        subtitlePath: subtitlePath,
        note: 'Subtitle saved as .srt',
      );
    }

    if (path == null) {
      throw const DownloaderException(
          'yt-dlp finished but did not report a file. Check the link and try again.');
    }

    onProgress?.call(1);
    return DownloadResult(
      filePath: path,
      title: title,
      author: '',
      subtitlePath: subtitlePath,
      note: subtitlePath != null
          ? 'Subtitle saved as .srt'
          : 'No subtitle track available for this video.',
    );
  } on PlatformException catch (e) {
    throw DownloaderException(_readable(e));
  } on DownloaderException {
    rethrow;
  } on Exception catch (e) {
    throw DownloaderException(_readable(e));
  } finally {
    _onProgress = null;
    _onStatus = null;
  }
}

String? _pickSubtitle(List<String> files) {
  if (files.isEmpty) return null;
  for (final String f in files) {
    final String lower = f.toLowerCase();
    if (lower.contains('.my.') || lower.endsWith('.my.srt')) return f;
  }
  return files.first;
}

String _baseName(String path) {
  final String name = path.split(Platform.pathSeparator).last;
  final int dot = name.lastIndexOf('.');
  return dot <= 0 ? name : name.substring(0, dot);
}

int _hmsToSeconds(String value) {
  final List<String> parts = value.split(':');
  int total = 0;
  for (final String part in parts) {
    total = total * 60 + (int.tryParse(part) ?? 0);
  }
  return total;
}

String _formatEta(int seconds) {
  if (seconds >= 3600) {
    return '${seconds ~/ 3600}h ${(seconds % 3600) ~/ 60}m';
  }
  if (seconds >= 60) {
    return '${seconds ~/ 60}m ${seconds % 60}s';
  }
  return '${seconds}s';
}

String _readable(Object error) {
  final String text = error is PlatformException
      ? (error.message ?? error.toString())
      : error.toString();
  final String trimmed = text
      .replaceFirst('PlatformException(', '')
      .replaceFirst('Exception: ', '')
      .trim();
  final String lower = trimmed.toLowerCase();
  if (lower.contains('unsupported url')) {
    return 'This link is not supported by yt-dlp.';
  }
  if (lower.contains('sign in to confirm')) {
    return 'YouTube is asking for sign-in from this network. Try again later.';
  }
  if (lower.contains('video unavailable')) return 'This video is unavailable.';
  return trimmed.length > 220 ? '${trimmed.substring(0, 220)}…' : trimmed;
}
