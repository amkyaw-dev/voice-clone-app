import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/main.dart';
import 'package:myanmar_voice_studio/state.dart';
import 'package:myanmar_voice_studio/tutorial.dart';

StudioState _readyState() {
  final StudioState state = StudioState();
  state.onboarded = true;
  state.permissionsDone = true;
  state.authed = true;
  state.tutorialDone = true;
  return state;
}

void main() {
  testWidgets('tutorial auto-starts after the first auth',
      (WidgetTester tester) async {
    final StudioState state = _readyState();
    state.tutorialDone = false;
    await tester.pumpWidget(StudioApp(state: state));
    await tester.pump();
    expect(state.tutorialActive, isTrue);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Continue walks every step and Try finishes the tour',
      (WidgetTester tester) async {
    final StudioState state = _readyState();
    await tester.pumpWidget(StudioApp(state: state));
    state.startTutorial();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('1 / ${kTutorialSteps.length}'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    for (int i = 1; i < kTutorialSteps.length; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('${i + 1} / ${kTutorialSteps.length}'), findsOneWidget);
    }

    expect(find.text('Try'), findsOneWidget);
    await tester.tap(find.text('Try'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(state.tutorialActive, isFalse);
    expect(state.tutorialDone, isTrue);
    expect(state.tab, 1);
  });

  testWidgets('End closes the tutorial from any step',
      (WidgetTester tester) async {
    final StudioState state = _readyState();
    await tester.pumpWidget(StudioApp(state: state));
    state.startTutorial();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('End'));
    await tester.pump();
    expect(state.tutorialActive, isFalse);
    expect(state.tutorialDone, isTrue);
  });
}
