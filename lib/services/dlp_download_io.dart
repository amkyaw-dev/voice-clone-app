import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'dlp_service.dart';
import 'file_store.dart';

Future<String> dlpDownload(
  String link, {
  required String fileName,
  void Function(double progress)? onProgress,
}) async {
  final http.Client client = http.Client();
  IOSink? sink;
  try {
    final http.StreamedResponse res = await client
        .send(http.Request('GET', Uri.parse(DlpService.downloadUrl(link))));
    if (res.statusCode != 200) {
      final String body = await res.stream.bytesToString();
      String message = 'Worker ${res.statusCode}';
      try {
        final Map<String, dynamic> json =
            (jsonDecode(body) as Map).cast<String, dynamic>();
        message = '${json['error'] ?? message}';
      } catch (_) {
        // Non-JSON error body.
      }
      throw DlpException(message);
    }
    final String dir = await outputDirectory();
    final File file = File('$dir/$fileName');
    sink = file.openWrite();
    final int total = res.contentLength ?? 0;
    int received = 0;
    await for (final List<int> chunk in res.stream) {
      sink.add(chunk);
      received += chunk.length;
      if (total > 0) onProgress?.call(received / total);
    }
    await sink.flush();
    await sink.close();
    sink = null;
    onProgress?.call(1);
    return file.path;
  } finally {
    await sink?.close();
    client.close();
  }
}
