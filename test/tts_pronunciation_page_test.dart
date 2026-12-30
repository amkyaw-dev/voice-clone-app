import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/main.dart';
import 'package:myanmar_voice_studio/state.dart';

void main() {
  testWidgets('TTS page previews how acronyms and cues will be read',
      (WidgetTester tester) async {
    final StudioState state = StudioState();
    state.onboarded = true;
    state.permissionsDone = true;
    state.authed = true;
    state.tutorialDone = true;
    state.tab = 2;
    state.setTtsText('ChatGPT က API နဲ့ (ဂီတ)');

    await tester.pumpWidget(StudioApp(state: state));
    state.go(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.drag(find.byType(ListView).first, const Offset(0, -260));
    await tester.pump();

    expect(find.text('Pronunciation'), findsOneWidget);
    expect(state.ttsSpokenText, 'Chat G P T က A P I နဲ့ ဂီတ');
    expect(find.text('Chat G P T က A P I နဲ့ ဂီတ'), findsOneWidget);
    expect(find.text('2 MY · 2 EN'), findsOneWidget);
  });
}
