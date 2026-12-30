import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/pages/auto_write_page.dart';
import 'package:myanmar_voice_studio/services/notes_store.dart';
import 'package:myanmar_voice_studio/state.dart';

StudioState _readyState() {
  final StudioState state = StudioState();
  state.onboarded = true;
  state.permissionsDone = true;
  state.authed = true;
  state.tutorialDone = true;
  return state;
}

Future<void> _pump(WidgetTester tester, StudioState state) =>
    tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AutoWritePage(state: state)),
    ));

void main() {
  testWidgets('header, save button and record meter are shown',
      (WidgetTester tester) async {
    await _pump(tester, _readyState());
    await tester.pump(); // settle the model/notes checks

    expect(find.text('Auto Write'), findsOneWidget);
    expect(find.text('Save Note'), findsOneWidget);
    // Host build has no ONNX engine, so the record hint is shown.
    expect(find.textContaining('Voice recording is unavailable'), findsOneWidget);
  });

  testWidgets('note text can be typed and the sheet opens empty',
      (WidgetTester tester) async {
    await _pump(tester, _readyState());
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'ပထမဆုံး မှတ်စု');
    expect(find.text('ပထမဆုံး မှတ်စု'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.notes_rounded));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // Notes start empty (no writable file system under the test harness).
    expect(find.text('No notes yet'), findsOneWidget);
  });

  test('a note survives the JSON round trip used by the store', () {
    final Note note = Note(
      id: 'n1',
      text: 'မြန်မာစကား မှတ်စု',
      createdAt: DateTime(2026, 12, 30, 10, 5),
    );
    final Note back =
        Note.fromJson(jsonDecode(jsonEncode(note.toJson())) as Map<String, dynamic>);
    expect(back.id, note.id);
    expect(back.text, note.text);
    expect(back.createdAt, note.createdAt);
  });
}