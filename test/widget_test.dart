import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/main.dart';
import 'package:myanmar_voice_studio/state.dart';

void main() {
  testWidgets('app gates on Notification + Storage permission first', (tester) async {
    await tester.pumpWidget(const StudioApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Permissions'), findsOneWidget);
    expect(find.text('Notification permission'), findsOneWidget);
    expect(find.text('Storage permission'), findsOneWidget);

    final FilledButton continueButton = tester.widget<FilledButton>(
      find.ancestor(of: find.text('Continue'), matching: find.byType(FilledButton)),
    );
    expect(continueButton.onPressed, isNull);
  });

  test('permissions must be granted before the app unlocks', () {
    final StudioState state = StudioState();
    state.finishPermissions();
    expect(state.permissionsDone, isFalse);

    state.notificationsGranted = true;
    state.finishPermissions();
    expect(state.permissionsDone, isFalse);

    state.storageGranted = true;
    state.finishPermissions();
    expect(state.permissionsDone, isTrue);
  });
}
