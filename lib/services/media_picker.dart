import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Every upload in the app goes through the system media picker.
enum MediaKind { audio, video, subtitles, text, html, image }

class PickedMedia {
  const PickedMedia({
    required this.name,
    required this.kind,
    required this.size,
    this.path,
    this.bytes,
  });

  final String name;
  final MediaKind kind;
  final int size;
  final String? path;
  final Uint8List? bytes;

  String get extension {
    final int dot = name.lastIndexOf('.');
    return dot == -1 ? '' : name.substring(dot + 1).toLowerCase();
  }

  Future<String> readText() async {
    if (bytes != null) return utf8.decode(bytes!, allowMalformed: true);
    return '';
  }
}

class MediaPicker {
  const MediaPicker._();

  static const Map<MediaKind, List<String>> _extensions =
      <MediaKind, List<String>>{
    MediaKind.audio: <String>[
      'mp3',
      'wav',
      'm4a',
      'aac',
      'ogg',
      'flac',
      'opus',
      'amr'
    ],
    MediaKind.video: <String>['mp4', 'mov', 'mkv', 'webm', 'avi', 'm4v', '3gp'],
    MediaKind.subtitles: <String>['srt', 'vtt', 'txt'],
    MediaKind.text: <String>['txt', 'md', 'srt', 'vtt'],
    MediaKind.html: <String>['html', 'htm'],
    MediaKind.image: <String>['png', 'jpg', 'jpeg', 'webp'],
  };

  static Future<PickedMedia?> pick(MediaKind kind) async {
    final List<PlatformFile> files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: _extensions[kind],
    );
    if (files.isEmpty) return null;
    final PlatformFile file = files.first;
    Uint8List? bytes;
    if (kind == MediaKind.subtitles ||
        kind == MediaKind.text ||
        kind == MediaKind.html) {
      bytes = await file.readAsBytes();
    }
    return PickedMedia(
      name: file.name,
      kind: kind,
      size: file.lengthSync() ?? bytes?.length ?? 0,
      path: file.path,
      bytes: bytes,
    );
  }
}
