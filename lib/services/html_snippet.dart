import 'package:flutter/material.dart';

/// Renders a small, safe subset of HTML as styled text for the on-device
/// HTML → MP4 renderer. Unknown tags are dropped and `script`/`style` bodies
/// are skipped, so the markup can never load remote content.
/// The text color defaults to a light "studio" tone for dark slides.

class HtmlSnippetStyle {
  const HtmlSnippetStyle({
    this.textColor = const Color(0xFFF2F4F8),
    this.accent = const Color(0xFF7FDBFF),
    this.baseSize = 21,
  });

  final Color textColor;
  final Color accent;
  final double baseSize;
}

class HtmlParagraph {
  const HtmlParagraph(this.spans, {this.align = TextAlign.left});

  final List<InlineSpan> spans;
  final TextAlign align;
}

class _Inline {
  const _Inline({this.sizeScale = 1, this.bold = false, this.italic = false,
      this.underline = false, this.lineThrough = false, this.color,
      this.highlight = false});
  final double sizeScale;
  final bool bold;
  final bool italic;
  final bool underline;
  final bool lineThrough;
  final Color? color;
  final bool highlight;
}

String _decodeEntities(String s) => s
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&nbsp;', ' ');

final RegExp _colorRe = RegExp(r'#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b');

const Set<String> _blockTags = <String>{
  'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'p', 'div', 'section', 'article',
  'header', 'footer', 'blockquote', 'center', 'ul', 'ol', 'table', 'hr',
};


/// Token list: each element is either a text run or a `<tag ...>` string.
List<String> _tokenize(String html) {
  final List<String> tokens = <String>[];
  final RegExp scan =
      RegExp(r'<!--[\s\S]*?-->|<![^>]*>|</?[a-zA-Z][a-zA-Z0-9]*[^>]*>');
  int last = 0;
  for (final RegExpMatch m in scan.allMatches(html)) {
    if (m.start > last) tokens.add(html.substring(last, m.start));
    tokens.add(m.group(0)!);
    last = m.end;
  }
  if (last < html.length) tokens.add(html.substring(last));
  return tokens;
}

Color? _parseColor(String attrs) {
  final RegExpMatch? m = _colorRe.firstMatch(attrs);
  if (m == null) return null;
  String hex = m.group(0)!.substring(1);
  if (hex.length == 3) {
    hex = hex.split('').map((String c) => '$c$c').join();
  }
  final int v = int.tryParse(hex, radix: 16) ?? 0;
  return Color(0xFF000000 | v);
}

/// Converts [html] into display paragraphs.
List<HtmlParagraph> parseHtmlToParagraphs(
  String html, {
  HtmlSnippetStyle style = const HtmlSnippetStyle(),
}) {
  final List<HtmlParagraph> out = <HtmlParagraph>[];
  final List<InlineSpan> cur = <InlineSpan>[];
  final List<_Inline> stack = <_Inline>[_Inline()];

  void flush(TextAlign align) {
    if (cur.length == 0) return;
    if (cur.length == 1 && cur.first is TextSpan &&
        (cur.first as TextSpan).text == ' ') {
      cur.clear();
      return;
    }
    out.add(HtmlParagraph(List<InlineSpan>.of(cur), align: align));
    cur.clear();
  }

  TextAlign currentAlign = TextAlign.left;
  bool skipUntilClose = false;
  String skipTag = 'script';

  for (final String token in _tokenize(html)) {
    if (token.startsWith('<')) {
      final RegExpMatch? m = RegExp(r'^</?([a-zA-Z][a-zA-Z0-9]*)([^>]*)>$')
          .firstMatch(token.trim());
      if (m == null) continue;
      final String tag = m.group(1)!.toLowerCase();
      final String attrs = m.group(2) ?? '';
      final bool closing = token.trim().startsWith('</');

      if (skipUntilClose) {
        if (closing && tag == skipTag) skipUntilClose = false;
        continue;
      }
      // Document wrappers carry no styling; treat them as transparent so a
      // full `<html><body>…</body></html>` file parses like its inner markup.
      if (tag == 'html' || tag == 'body') continue;
      if (!closing && (tag == 'script' || tag == 'style' || tag == 'head' ||
          tag == 'meta' || tag == 'title' || tag == 'template')) {
        skipUntilClose = true;
        skipTag = tag;
        continue;
      }
      if (tag == 'br' && !closing) {
        cur.add(const TextSpan(text: '\n'));
        continue;
      }
      if (tag == 'hr' && !closing) {
        flush(currentAlign);
        out.add(HtmlParagraph(<InlineSpan>[
          TextSpan(text: '—' * 24,
              style: TextStyle(color: style.accent.withOpacity(0.5)))
        ], align: TextAlign.center));
        continue;
      }
      if (tag == 'li' && !closing) {
        cur.add(TextSpan(text: '•  ', style: TextStyle(color: style.accent)));
        continue;
      }
      if (tag == 'img' && !closing) continue;

      if (_blockTags.contains(tag)) {
        if (closing) {
          flush(currentAlign);
          currentAlign = TextAlign.left;
          stack.length = 1;
        } else {
          flush(currentAlign);
          if (tag == 'center' || tag == 'blockquote') {
            currentAlign = TextAlign.center;
          }
          if (tag == 'h1' || tag == 'h2' || tag == 'h3') {
            final double scale = tag == 'h1' ? 2.1 : (tag == 'h2' ? 1.65 : 1.35);
            stack.add(_Inline(sizeScale: scale, bold: true));
          } else if (tag == 'h4' || tag == 'h5') {
            stack.add(_Inline(sizeScale: 1.15, bold: true));
          } else {
            stack.add(_Inline());
          }
        }
        continue;
      }

      // Inline tags
      final _Inline top = stack.last;
      final _Inline next;
      switch (tag) {
        case 'b': case 'strong':
          next = _Inline(sizeScale: top.sizeScale, bold: true,
              italic: top.italic, underline: top.underline,
              lineThrough: top.lineThrough, color: top.color,
              highlight: top.highlight);
          break;
        case 'i': case 'em':
          next = _Inline(sizeScale: top.sizeScale, bold: top.bold,
              italic: true, underline: top.underline,
              lineThrough: top.lineThrough, color: top.color,
              highlight: top.highlight);
          break;
        case 'u':
          next = _Inline(sizeScale: top.sizeScale, bold: top.bold,
              italic: top.italic, underline: true,
              lineThrough: top.lineThrough, color: top.color,
              highlight: top.highlight);
          break;
        case 's': case 'del': case 'strike':
          next = _Inline(sizeScale: top.sizeScale, bold: top.bold,
              italic: top.italic, underline: top.underline,
              lineThrough: true, color: top.color,
              highlight: top.highlight);
          break;
        case 'small':
          next = _Inline(sizeScale: (top.sizeScale * 0.85), bold: top.bold,
              italic: top.italic, underline: top.underline,
              lineThrough: top.lineThrough, color: top.color,
              highlight: top.highlight);
          break;
        case 'mark':
          next = _Inline(sizeScale: top.sizeScale, bold: top.bold,
              italic: top.italic, underline: top.underline,
              lineThrough: top.lineThrough, color: top.color,
              highlight: true);
          break;
        case 'font':
          next = _Inline(sizeScale: top.sizeScale, bold: top.bold,
              italic: top.italic, underline: top.underline,
              lineThrough: top.lineThrough,
              color: _parseColor(attrs) ?? top.color,
              highlight: top.highlight);
          break;
        default:
          next = top;
      }
      if (closing) {
        // A closing tag with nothing open must not pop the base frame.
        if (stack.length > 1) stack.removeAt(stack.length - 1);
      } else {
        stack.add(next);
      }
      continue;
    }
    // Plain text run
    if (skipUntilClose) continue;
    final String text = _decodeEntities(token);
    if (text.isEmpty) continue;
    final _Inline s = stack.last;
    Color color = s.color ?? style.textColor;
    Color? bg;
    if (s.highlight) {
      bg = const Color(0xFF334455);
      color = const Color(0xFFFFFFCC);
    }
    cur.add(TextSpan(
      text: text,
      style: TextStyle(
        fontSize: style.baseSize * s.sizeScale,
        color: color,
        backgroundColor: bg,
        fontWeight: s.bold ? FontWeight.w700 : FontWeight.w400,
        fontStyle: s.italic ? FontStyle.italic : FontStyle.normal,
        decoration: s.underline
            ? TextDecoration.underline
            : (s.lineThrough ? TextDecoration.lineThrough : null),
        height: 1.4,
      ),
    ));
  }
  flush(currentAlign);
  if (out.length == 0) {
    out.add(HtmlParagraph(<InlineSpan>[
      TextSpan(text: 'Empty HTML', style: TextStyle(color: style.accent))
    ], align: TextAlign.center));
  }
  return out;
}

/// Flutter widget previewing [html] at [style]; used both live in the UI and
/// as the capture target for the renderer.
class HtmlSnippetView extends StatelessWidget {
  const HtmlSnippetView(this.html, {super.key, this.style});

  final String html;
  final HtmlSnippetStyle? style;

  @override
  Widget build(BuildContext context) {
    final HtmlSnippetStyle s =
        style ?? const HtmlSnippetStyle();
    final List<HtmlParagraph> paragraphs =
        parseHtmlToParagraphs(html, style: s);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final HtmlParagraph p in paragraphs)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text.rich(
              TextSpan(children: p.spans),
              textAlign: p.align,
              overflow: TextOverflow.clip,
            ),
          ),
      ],
    );
  }
}