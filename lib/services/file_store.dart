import 'file_store_io.dart' if (dart.library.html) 'file_store_web.dart'
    as impl;

/// One file in the app's output folder (downloads, subtitles, TTS audio).
class OutputFile {
  const OutputFile({
    required this.name,
    required this.path,
    required this.bytes,
    required this.modified,
  });

  final String name;
  final String path;
  final int bytes;
  final DateTime modified;

  bool get isAudio =>
      name.endsWith('.wav') || name.endsWith('.mp3') || name.endsWith('.m4a');

  String get sizeLabel {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) return '${(bytes / 1024).round()} KB';
    return '$bytes B';
  }
}

/// Folder where downloads, subtitles and rendered media are written.
Future<String> outputDirectory() => impl.outputDirectory();

/// Files currently stored in the output folder, newest first.
Future<List<OutputFile>> listOutputs() => impl.listOutputs();

Future<void> deleteOutput(String path) => impl.deleteOutput(path);
