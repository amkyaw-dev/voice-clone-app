import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/pages/clone_page.dart';
import 'package:myanmar_voice_studio/pages/render_page.dart';
import 'package:myanmar_voice_studio/state.dart';
import 'package:myanmar_voice_studio/theme.dart';

Widget _host(Widget child) => MaterialApp(
      theme: studioTheme(gray: true),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('clone result exposes WAV and MP3 export',
      (WidgetTester tester) async {
    final StudioState state = StudioState();
    state.cloned = true;
    state.clonePath = '/tmp/clone.wav';
    await tester.pumpWidget(_host(ClonePage(state: state)));
    await tester.pump();
    expect(find.text('Save WAV'), findsOneWidget);
    expect(find.text('Save MP3'), findsOneWidget);
    expect(find.text('Clone result'), findsOneWidget);
  });

  testWidgets('render preview opens a preview sheet before rendering',
      (WidgetTester tester) async {
    final StudioState state = StudioState();
    state.htmlCode = '<h1>Hello</h1>';
    await tester.pumpWidget(_host(RenderPage(state: state)));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Preview sheet'), 300);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Preview sheet'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Preview'), findsOneWidget);
    expect(find.byType(PillButton), findsWidgets);
  });
}
