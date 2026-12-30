import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/pages/render_page.dart';
import 'package:myanmar_voice_studio/state.dart';
import 'package:myanmar_voice_studio/theme.dart';

const String doc = '''<!DOCTYPE html>
<html lang="my">
<head>
  <meta charset="utf-8">
  <title>Myanmar Ad</title>
  <style>
    body { background: #0b1020; color: #fff; font-family: sans-serif; }
    .title { font-size: 28px; font-weight: 700; }
  </style>
  <script>console.log('x');</script>
</head>
<body>
  <div class="card">
    <h1 class="title">မင်္ဂလာပါ</h1>
    <p>ဒါက စမ်းသပ်ကြော်ငြာ <b>bold</b> ဖြစ်ပါတယ်။</p>
    <ul><li>တစ်</li><li>နှစ်</li></ul>
  </div>
</body>
</html>
''';

void main() {
  testWidgets('paste full HTML document -> preview shows text',
      (WidgetTester tester) async {
    final StudioState state = StudioState();
    await tester.pumpWidget(MaterialApp(
      theme: studioTheme(gray: true),
      home: Scaffold(body: RenderPage(state: state)),
    ));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.code_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField).last, doc);
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(state.htmlCode, contains('မင်္ဂလာပါ'));
    final Finder rich = find.byWidgetPredicate((Widget w) {
      if (w is Text && w.textSpan != null) {
        return w.textSpan!.toPlainText().contains('မင်္ဂလာပါ');
      }
      return false;
    });
    expect(rich, findsWidgets, reason: 'preview should show the HTML text');
  });
}
