/// Wraps an HTML fragment into a full document the browser engine can paint;
/// complete documents (with an `<html>` tag) pass through untouched.
String browserDocument(String html) {
  final String trimmed = html.replaceFirst(RegExp('^\uFEFF'), '').trim();
  if (RegExp(r'<html[\s>]', caseSensitive: false).hasMatch(trimmed)) {
    return trimmed;
  }
  return '<!DOCTYPE html><html><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width, initial-scale=1">'
      '<style>html,body{margin:0;height:100%;background:#0A0F1A;color:#F2F4F8;'
      'font-family:sans-serif;}img,video,canvas{max-width:100%;}</style>'
      '</head><body>$trimmed</body></html>';
}
