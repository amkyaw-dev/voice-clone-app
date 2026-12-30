import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/pages/recents_page.dart';
import 'package:myanmar_voice_studio/services/file_store.dart';
import 'package:myanmar_voice_studio/state.dart';

StudioState _readyState() {
  final StudioState state = StudioState();
  state.onboarded = true;
  state.permissionsDone = true;
  state.authed = true;
  state.tutorialDone = true;
  return state;
}

List<OutputFile> _twoFiles() {
  final DateTime now = DateTime(2026, 12, 30, 12);
  return <OutputFile>[
    OutputFile(name: 'a.mp3', path: '/a.mp3', bytes: 1024, modified: now),
    OutputFile(name: 'b.txt', path: '/b.txt', bytes: 2048, modified: now),
  ];
}

Future<void> _openWithFiles(WidgetTester tester, StudioState state) async {
  await tester.pumpWidget(MaterialApp(home: RecentsPage(state: state)));
  await tester.pump(); // let the post-frame refreshOutputs finish
  state.outputs = _twoFiles();
  state.notifyListeners();
  await tester.pump();
}

void main() {
  testWidgets('recent list rebuilds from live output state',
      (WidgetTester tester) async {
    final StudioState state = _readyState();
    state.outputsLoaded = true;
    await _openWithFiles(tester, state);

    expect(find.text('a.mp3'), findsOneWidget);
    expect(find.text('b.txt'), findsOneWidget);

    // A delete refreshes state.outputs; the list must follow it.
    state.outputs = <OutputFile>[state.outputs[1]];
    state.notifyListeners();
    await tester.pump();

    expect(find.text('a.mp3'), findsNothing);
    expect(find.text('b.txt'), findsOneWidget);
  });

  testWidgets('the delete button removes the file from the list',
      (WidgetTester tester) async {
    final StudioState state = _readyState();
    state.outputsLoaded = true;
    await _openWithFiles(tester, state);

    await tester.tap(find.byTooltip('Delete').first);
    // removeOutput touches the real file system, which only resolves while
    // real async is allowed to run (deleteOutput + refreshOutputs).
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    expect(find.text('a.mp3'), findsNothing);
  });
}
