/// Subtitle helpers shared by the downloader and the TTS upload flow.
class CaptionCue {
  const CaptionCue(
      {required this.start, required this.end, required this.text});
  final Duration start;
  final Duration end;
  final String text;
}

const Duration _unknownDuration = Duration.zero;
Duration _safe(Duration d) => d.isNegative ? _unknownDuration : d;

String formatTimestamp(Duration d, {String separator = ','}) {
  final Duration v = _safe(d);
  String two(int n) => n.toString().padLeft(2, '0');
  final int ms = v.inMilliseconds % 1000;
  return '${two(v.inHours)}:${two(v.inMinutes % 60)}:${two(v.inSeconds % 60)}'
      '$separator${ms.toString().padLeft(3, '0')}';
}

/// Builds an `.srt` file with sequential numbering.
String cuesToSrt(List<CaptionCue> cues) {
  final StringBuffer out = StringBuffer();
  int index = 1;
  for (final CaptionCue cue in cues) {
    final String text = cue.text.trim();
    if (text.isEmpty) continue;
    out.writeln(index++);
    out.writeln(
        '${formatTimestamp(cue.start)} --> ${formatTimestamp(cue.end)}');
    out.writeln(text);
    out.writeln();
  }
  return out.toString();
}

/// Converts WebVTT text (what YouTube serves) into `.srt`.
String vttToSrt(String vtt) {
  final List<String> lines =
      vtt.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
  final RegExp timecode = RegExp(r'(?:(\d{1,3}):)?(\d{2}):(\d{2})\.(\d{3})');
  String normalize(String raw) {
    final Match? m = timecode.firstMatch(raw);
    if (m == null) return raw;
    final String h = (m.group(1) ?? '0').padLeft(2, '0');
    return '$h:${m.group(2)}:${m.group(3)},${m.group(4)}';
  }

  final StringBuffer out = StringBuffer();
  int index = 1;
  for (int i = 0; i < lines.length; i++) {
    final String line = lines[i].trim();
    if (!line.contains('-->')) continue;
    final List<String> parts = line.split('-->');
    if (parts.length != 2) continue;
    final String start = normalize(parts[0].trim());
    final String end = normalize(parts[1].trim());
    final StringBuffer cue = StringBuffer();
    for (int j = i + 1; j < lines.length; j++) {
      final String text = lines[j].trim();
      if (text.isEmpty || text.contains('-->')) break;
      final String cleaned = text.replaceAll(RegExp(r'<[^>]+>'), '');
      if (cleaned.trim().isEmpty) continue;
      cue.writeln(cleaned);
    }
    if (cue.toString().trim().isEmpty) continue;
    out.writeln(index++);
    out.writeln('$start --> $end');
    out.write(cue);
    out.writeln();
  }
  return out.toString();
}

/// Plain text of a subtitle file, cue by cue.
String srtToPlainText(String raw) {
  final String normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final List<String> out = <String>[];
  for (final String line in normalized.split('\n')) {
    final String t = line.trim();
    if (t.isEmpty) continue;
    if (RegExp(r'^\d+$').hasMatch(t)) continue;
    if (t.contains('-->')) continue;
    if (t.startsWith('WEBVTT') || t.startsWith('NOTE')) continue;
    out.add(t.replaceAll(RegExp(r'<[^>]+>'), ''));
  }
  return out.join('\n');
}
