import 'dart:convert';

import 'package:http/http.dart' as http;

import 'dlp_download.dart';

/// One link the Telegram bot resolved — handed to the app through the worker's
/// inbox so a video sent to the bot also lands in the app.
class DlpJob {
  const DlpJob({
    required this.id,
    required this.platform,
    required this.url,
    required this.title,
    required this.author,
    required this.cover,
    required this.mediaUrl,
    required this.size,
    required this.createdAt,
  });

  factory DlpJob.fromJson(Map<String, dynamic> json) => DlpJob(
        id: '${json['id'] ?? ''}',
        platform: '${json['platform'] ?? 'tiktok'}',
        url: '${json['url'] ?? ''}',
        title: '${json['title'] ?? 'Untitled'}',
        author: '${json['author'] ?? ''}',
        cover: '${json['cover'] ?? ''}',
        mediaUrl: '${json['mediaUrl'] ?? ''}',
        size: (json['size'] as num?)?.toInt() ?? 0,
        createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      );

  final String id;
  final String platform;
  final String url;
  final String title;
  final String author;
  final String cover;
  final String mediaUrl;
  final int size;
  final int createdAt;

  String get fileName {
    final String safeId = id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return 'ANT_Bot_${createdAt > 0 ? createdAt : safeId}_$safeId.mp4';
  }
}

/// Video metadata the worker resolved for a link (probe).
class DlpMediaInfo {
  const DlpMediaInfo({
    required this.platform,
    required this.id,
    required this.title,
    required this.author,
    required this.cover,
    required this.duration,
    required this.hasMedia,
  });

  factory DlpMediaInfo.fromJson(Map<String, dynamic> json) => DlpMediaInfo(
        platform: '${json['platform'] ?? ''}',
        id: '${json['id'] ?? ''}',
        title: '${json['title'] ?? 'Untitled'}',
        author: '${json['author'] ?? ''}',
        cover: '${json['cover'] ?? ''}',
        duration: (json['duration'] as num?)?.toInt() ?? 0,
        hasMedia: ((json['media'] as List<dynamic>?) ?? <dynamic>[]).isNotEmpty,
      );

  final String platform;
  final String id;
  final String title;
  final String author;
  final String cover;
  final int duration;
  final bool hasMedia;
}

class DlpException implements Exception {
  const DlpException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// GET with retries: phones switching networks drop the socket with
/// "Software caused connection abort" before any reply comes back.
Future<http.Response> workerGet(
  Uri uri, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  Object? lastError;
  for (int attempt = 0; attempt < 3; attempt++) {
    try {
      return await http.get(uri, headers: const <String, String>{
        'Cache-Control': 'no-cache'
      }).timeout(timeout);
    } catch (error) {
      lastError = error;
      if (attempt < 2) {
        await Future<void>.delayed(Duration(milliseconds: 600 * (attempt + 1)));
      }
    }
  }
  throw DlpException(workerErrorMessage(lastError));
}

/// Turns a transport failure into something a phone user can act on.
String workerErrorMessage(Object? error) {
  final String raw = '$error'.toLowerCase();
  const List<String> network = <String>[
    'socketexception',
    'clientexception',
    'connection',
    'timeout',
    'failed host lookup',
    'network',
    'handshake',
  ];
  for (final String needle in network) {
    if (raw.contains(needle)) {
      return 'အင်တာနက် ချိတ်ဆက်မှု မတည်ငြိမ်ပါ — ထပ်ကြိုးစားပေးပါ။';
    }
  }
  return 'ဆာဗာနှင့် ချိတ်ဆက်၍ မရပါ — ထပ်ကြိုးစားပေးပါ။';
}

/// Client for the Cloudflare worker that backs the Telegram download bot
/// (`worker/dlp/worker.js`, deployed at [base]).
class DlpService {
  static const String base = 'https://dlp.burme.workers.dev';
  static const String key = 'c58ef0375e8c53127a457a3b155dd006';
  static const String botUsername = 'AmkyawDev_Bot';

  static String get botLink => 'https://t.me/$botUsername';

  /// Server-side download: the worker resolves the link and streams the video
  /// in a single request (TikTok's own CDN URLs are IP-bound, so the app
  /// cannot fetch them directly).
  static String downloadUrl(
    String link, {
    String? quality,
    bool audio = false,
  }) {
    final StringBuffer url = StringBuffer(
        '$base/api/download?url=${Uri.encodeComponent(link)}&key=$key');
    if (quality != null && quality.isNotEmpty) {
      url.write('&q=${Uri.encodeComponent(quality)}');
    }
    if (audio) url.write('&audio=1');
    return url.toString();
  }

  /// Title / author / cover / duration for [link], resolved on the worker.
  static Future<DlpMediaInfo> resolve(String link) async {
    final http.Response res = await workerGet(Uri.parse(
        '$base/api/resolve?url=${Uri.encodeComponent(link)}&key=$key'));
    Map<String, dynamic> body = <String, dynamic>{};
    try {
      body = (jsonDecode(res.body) as Map).cast<String, dynamic>();
    } catch (_) {
      // Non-JSON body (worker/downstream failure).
    }
    if (res.statusCode != 200 || body['ok'] != true) {
      throw DlpException('${body['error'] ?? 'Bot service ${res.statusCode}'}');
    }
    return DlpMediaInfo.fromJson(body);
  }

  static Future<List<DlpJob>> inbox() async {
    final http.Response res =
        await workerGet(Uri.parse('$base/api/inbox?key=$key'));
    if (res.statusCode != 200) {
      throw DlpException('Bot service ${res.statusCode}');
    }
    final Map<String, dynamic> body =
        (jsonDecode(res.body) as Map).cast<String, dynamic>();
    if (body['ok'] != true) {
      throw DlpException('${body['error'] ?? 'Bot service error'}');
    }
    final List<dynamic> jobs = (body['jobs'] as List<dynamic>?) ?? <dynamic>[];
    return jobs
        .map((dynamic e) => DlpJob.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  /// Best-effort removal of jobs the app already downloaded.
  static Future<void> ack(List<String> ids) async {
    if (ids.isEmpty) return;
    try {
      await http
          .post(
            Uri.parse('$base/api/inbox/ack?key=$key'),
            headers: <String, String>{'content-type': 'application/json'},
            body: jsonEncode(<String, dynamic>{'ids': ids}),
          )
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      // The app also remembers pulled ids locally.
    }
  }

  /// Downloads [link] into the app's output folder and reports progress in
  /// 0..1. YouTube is resolved on the phone (YouTube blocks the worker's IP);
  /// TikTok and the bot inbox stream from the worker.
  static Future<String> download(
    String link, {
    required String fileName,
    String? quality,
    bool audio = false,
    void Function(double progress)? onProgress,
  }) async {
    // YouTube refuses to hand media URLs to the worker's datacenter IP, so
    // the phone asks YouTube itself and streams the result directly.
    final String? direct =
        await youtubeUrl(link, quality: quality, audio: audio);
    return dlpDownload(
      direct ?? downloadUrl(link, quality: quality, audio: audio),
      fileName: fileName,
      onProgress: onProgress,
    );
  }

  static const String _ytUa =
      'com.google.android.apps.youtube.vr.oculus/1.60.19 '
      '(Linux; U; Android 12; en_US; Quest 3; Build/SQ3A.220605.009.A1) gzip';

  static const Map<String, dynamic> _ytClient = <String, dynamic>{
    'clientName': 'ANDROID_VR',
    'clientVersion': '1.60.19',
    'deviceMake': 'Oculus',
    'deviceModel': 'Quest 3',
    'androidSdkVersion': 32,
    'osName': 'Android',
    'osVersion': '12',
    'hl': 'en',
    'gl': 'US',
  };

  /// The 11-character video id of a YouTube link, or null for other links.
  static String? youtubeId(String link) {
    final RegExpMatch? m = RegExp(
      r'(?:v=|/shorts/|/live/|/embed/|youtu\.be/)([\w-]{11})',
    ).firstMatch(link);
    return m?.group(1);
  }

  /// Resolves a direct media URL for a YouTube link on the phone. The
  /// ANDROID_VR player client still returns progressive URLs without a PO
  /// token. Returns null when the link is not YouTube or nothing resolved.
  static Future<String?> youtubeUrl(
    String link, {
    String? quality,
    bool audio = false,
  }) async {
    final String? id = youtubeId(link);
    if (id == null) return null;
    try {
      final http.Response res = await http
          .post(
            Uri.parse('https://www.youtube.com/youtubei/v1/player'),
            headers: const <String, String>{
              'content-type': 'application/json',
              'user-agent': _ytUa,
            },
            body: jsonEncode(<String, dynamic>{
              'context': <String, dynamic>{'client': _ytClient},
              'videoId': id,
              'contentCheckOk': true,
              'racyCheckOk': true,
            }),
          )
          .timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) return null;
      final Map<String, dynamic> body =
          (jsonDecode(res.body) as Map).cast<String, dynamic>();
      final Map<String, dynamic> streaming =
          ((body['streamingData'] as Map?) ?? <String, dynamic>{})
              .cast<String, dynamic>();
      List<Map<String, dynamic>> entries(String key) =>
          ((streaming[key] as List<dynamic>?) ?? <dynamic>[])
              .cast<Map<String, dynamic>>()
              .where((Map<String, dynamic> m) =>
                  '${m['url'] ?? ''}'.isNotEmpty)
              .toList();
      if (audio) {
        final List<Map<String, dynamic>> clips = entries('adaptiveFormats')
            .where((Map<String, dynamic> m) =>
                '${m['mimeType'] ?? ''}'.startsWith('audio/'))
            .toList();
        // Prefer m4a (it converts to MP3 cleanly) then the highest bitrate.
        clips.sort((Map<String, dynamic> a, Map<String, dynamic> b) {
          final int ma = '${a['mimeType']}'.contains('audio/mp4') ? 1 : 0;
          final int mb = '${b['mimeType']}'.contains('audio/mp4') ? 1 : 0;
          return mb.compareTo(ma) != 0
              ? mb.compareTo(ma)
              : ((b['bitrate'] as num?) ?? 0)
                  .compareTo((a['bitrate'] as num?) ?? 0);
        });
        return clips.isEmpty ? null : '${clips.first['url']}';
      }
      final List<Map<String, dynamic>> videos = entries('formats')
          .where((Map<String, dynamic> m) =>
              '${m['mimeType'] ?? ''}'.startsWith('video/'))
          .toList();
      if (videos.isEmpty) return null;
      final int wanted =
          int.tryParse('${quality ?? ''}'.replaceAll(RegExp(r'\D'), '')) ?? 0;
      if (wanted > 0) {
        videos.sort((Map<String, dynamic> a, Map<String, dynamic> b) {
          final int da = (((a['height'] as num?) ?? 0) - wanted).abs().toInt();
          final int db = (((b['height'] as num?) ?? 0) - wanted).abs().toInt();
          return da.compareTo(db);
        });
      } else {
        videos.sort((Map<String, dynamic> a, Map<String, dynamic> b) =>
            ((b['height'] as num?) ?? 0)
                .compareTo((a['height'] as num?) ?? 0));
      }
      return '${videos.first['url']}';
    } catch (_) {
      return null;
    }
  }
}
