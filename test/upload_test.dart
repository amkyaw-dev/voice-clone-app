import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/pages/tts_page.dart';
import 'package:myanmar_voice_studio/state.dart';
import 'package:myanmar_voice_studio/services/subtitles.dart';

void main() {
  const String srt = '''1
00:00:01,000 --> 00:00:03,500
မင်္ဂလာပါ

2
00:00:04,000 --> 00:00:06,000
ကျွန်တော် အဆင်ပြေပါတယ်
''';

  test('srtToPlainText keeps only the spoken lines', () {
    expect(srtToPlainText(srt), 'မင်္ဂလာပါ\nကျွန်တော် အဆင်ပြေပါတယ်');
  });

  test('uploadedKind survives until the file is cleared', () {
    final StudioState state = StudioState();
    state.applyUpload('movie.vtt', 'WEBVTT\n\n1\n00:00:01.000 --> 00:00:02.000\nမင်္ဂလာပါ');
    expect(state.uploadedKind, 'vtt');
  });

  test('applyUpload loads .srt and .txt scripts', () {
    final StudioState state = StudioState();
    state.applyUpload('movie.srt', srt);
    expect(state.uploadedKind, 'srt');
    expect(state.uploadedName, 'movie.srt');
    expect(state.ttsText, 'မင်္ဂလာပါ\nကျွန်တော် အဆင်ပြေပါတယ်');

    state.applyUpload('script.txt', '  နေကောင်းလား  ');
    expect(state.uploadedKind, 'txt');
    expect(state.ttsText, 'နေကောင်းလား');

    state.clearUpload();
    expect(state.uploadedName, isNull);
    expect(state.ttsText, isEmpty);
  });

  testWidgets('TTS input shows the uploaded format badge',
      (WidgetTester tester) async {
    final StudioState state = StudioState();
    state.applyUpload('movie.srt', srt);
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: TtsPage(state: state))));
    await tester.pump();

    expect(find.text('SRT format'), findsOneWidget);

    state.applyUpload('script.txt', 'နေကောင်းလား');
    // Re-mount reading the new state (the page only listens while inside the
    // app's phone shell).
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: TtsPage(state: state))));
    await tester.pump();
    expect(find.text('TXT format'), findsOneWidget);
    expect(find.text('SRT format'), findsNothing);
  });

}
