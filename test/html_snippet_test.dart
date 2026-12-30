import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/services/html_snippet.dart';

String _text(InlineSpan span) {
  final StringBuffer sb = StringBuffer();
  void walk(InlineSpan s) {
    if (s is TextSpan) {
      sb.write(s.text);
      for (final InlineSpan child in s.children ?? const <InlineSpan>[]) {
        walk(child);
      }
    }
  }

  walk(span);
  return sb.toString();
}

void main() {
  test('renders plain text and entities', () {
    final List<HtmlParagraph> ps = parseHtmlToParagraphs(
        '<p>Hello &amp; မင်္ဂလာပါ</p>');
    expect(ps, hasLength(1));
    expect(_text(ps.single.spans.first), 'Hello & မင်္ဂလာပါ');
  });

  test('strips scripts and styles', () {
    final List<HtmlParagraph> ps = parseHtmlToParagraphs(
        '<script>evil()</script><p>ok</p><style>body{}</style>');
    expect(ps, hasLength(1));
    expect(_text(ps.single.spans.first), 'ok');
  });

  test('supports headings bold and centering', () {
    final List<HtmlParagraph> ps = parseHtmlToParagraphs(
        '<h1>Title</h1><center><p>center text</p></center>');
    expect(ps, hasLength(2));
    final TextStyle? h1 = (ps[0].spans.single as TextSpan).style;
    expect(h1?.fontWeight, FontWeight.w700);
    expect(h1!.fontSize, greaterThan(20));
    expect(_text(ps[0].spans.single), 'Title');
    expect(ps[1].align, TextAlign.center);
    expect(_text(ps[1].spans.single), 'center text');
  });

  test('inline emphasis', () {
    final List<HtmlParagraph> ps =
        parseHtmlToParagraphs('<p>a <b>bold</b> <i>ite</i></p>');
    String full = '';
    for (final InlineSpan s in ps.single.spans) {
      full += _text(s);
    }
    expect(full, 'a bold ite');
    final TextSpan bold = ps.single.spans
        .cast<TextSpan>()
        .firstWhere((TextSpan s) => s.text == 'bold');
    final TextSpan ite = ps.single.spans
        .cast<TextSpan>()
        .firstWhere((TextSpan s) => s.text == 'ite');
    expect(bold.style?.fontWeight, FontWeight.w700);
    expect(ite.style?.fontStyle, FontStyle.italic);
  });

  test('handles hr and li', () {
    final List<HtmlParagraph> ps =
        parseHtmlToParagraphs('<hr><ul><li>one</li></ul>');
    expect(ps.length, greaterThanOrEqualTo(1));
  });

  test('empty produces placeholder', () {
    final List<HtmlParagraph> ps = parseHtmlToParagraphs('');
    expect(ps.single.spans.single, isA<TextSpan>());
  });

  test('a full html document renders its body text', () {
    final List<HtmlParagraph> ps = parseHtmlToParagraphs(
        '<!DOCTYPE html><html><head><title>t</title>'
        '<style>h1{color:red}</style></head>'
        '<body><h1>Hello Preview</h1><p>Second line</p></body></html>');
    final String all = ps
        .map((HtmlParagraph p) =>
            p.spans.map(_text).join())
        .join('|');
    expect(all, contains('Hello Preview'));
    expect(all, contains('Second line'));
    expect(all, isNot(contains('DOCTYPE')));
    expect(all, isNot(contains('color:red')));
  });

  test('stray closing tags do not empty the inline stack', () {
    final List<HtmlParagraph> ps =
        parseHtmlToParagraphs('</span></b></div><p>still here</p></body>');
    expect(ps, isNotEmpty);
    expect(_text(ps.first.spans.first), 'still here');
  });
}