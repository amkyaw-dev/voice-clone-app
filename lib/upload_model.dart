/// A text file picked from the device (`.srt` or `.txt`).
class PickedText {
  const PickedText({required this.name, required this.content});
  final String name;
  final String content;
}

/// Strips SRT cue numbers and timestamps, keeping only the spoken lines.
String srtToPlainText(String raw) {
  final List<String> lines = raw
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  final List<String> out = <String>[];
  final RegExp timecode = RegExp(r'^\s*\d{1,2}:\d{2}:\d{2}[,.]\d{1,3}\s*-->');
  final RegExp index = RegExp(r'^\s*\d+\s*$');
  for (final String line in lines) {
    final String t = line.trim();
    if (t.isEmpty || index.hasMatch(t) || timecode.hasMatch(t)) continue;
    out.add(t.replaceAll(RegExp(r'<[^>]+>'), ''));
  }
  return out.join('\n');
}
