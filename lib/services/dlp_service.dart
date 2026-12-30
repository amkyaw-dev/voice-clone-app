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
  static String downloadUrl(String link) =>
      '$base/api/download?url=${Uri.encodeComponent(link)}&key=$key';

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

  /// Downloads [link] through the worker and reports progress in 0..1.
  static Future<String> download(
    String link, {
    required String fileName,
    void Function(double progress)? onProgress,
  }) =>
      dlpDownload(link, fileName: fileName, onProgress: onProgress);
}
