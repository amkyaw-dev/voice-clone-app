import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/main.dart';
import 'package:myanmar_voice_studio/pages/permission_gate_page.dart';
import 'package:myanmar_voice_studio/state.dart';
import 'package:myanmar_voice_studio/theme.dart';

void main() {
  testWidgets('app starts on the Get Started screen', (tester) async {
    await tester.pumpWidget(const StudioApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Permissions'), findsNothing);
  });

  testWidgets('tapping Get Started opens the permission gate', (tester) async {
    await tester.pumpWidget(const StudioApp());
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Get Started'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Permissions'), findsOneWidget);
    expect(find.text('Get Started'), findsNothing);
  });

  test('flow order is Get Started -> Permissions -> Home', () {
    final StudioState state = StudioState();
    expect(state.onboarded, isFalse);

    state.finishOnboarding();
    expect(state.onboarded, isTrue);
    expect(state.permissionsDone, isFalse);

    state.finishPermissions();
    expect(state.permissionsDone, isFalse, reason: 'needs both permissions');

    state.notificationsGranted = true;
    state.storageGranted = true;
    state.microphoneGranted = true;
    state.finishPermissions();
    expect(state.permissionsDone, isTrue);
  });

  testWidgets('permission gate keeps Continue disabled until both granted',
      (tester) async {
    final StudioState state = StudioState();
    await tester
        .pumpWidget(MaterialApp(home: PermissionGatePage(state: state)));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Notification permission'), findsOneWidget);
    expect(find.text('Storage permission'), findsOneWidget);

    final FilledButton continueButton = tester.widget<FilledButton>(
      find.ancestor(
          of: find.text('Continue'), matching: find.byType(FilledButton)),
    );
    expect(continueButton.onPressed, isNull);
  });

  testWidgets('Black / Gray switch repaints the running app', (tester) async {
    final StudioState state = StudioState()
      ..onboarded = true
      ..permissionsDone = true
      ..authed = true
      ..settingsAsRoot = true;

    await tester.pumpWidget(StudioApp(state: state));
    await tester.pump(const Duration(milliseconds: 400));

    bool paints(Color color) => tester
        .widgetList<ColoredBox>(find.byType(ColoredBox))
        .any((ColoredBox box) => box.color == color);

    expect(C.isDay, isFalse);
    expect(find.text('Night Mode'), findsOneWidget);

    await tester.tap(find.text('Gray'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(state.grayMode, isTrue);
    expect(C.isDay, isTrue);
    expect(paints(const Color(0xFFF2F2F7)), isTrue,
        reason: 'day background should be painted after tapping Gray');

    await tester.tap(find.text('Black'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(state.grayMode, isFalse);
    expect(C.isDay, isFalse);
    expect(paints(const Color(0xFF000000)), isTrue,
        reason: 'night background should return after tapping Black');
  });
}
