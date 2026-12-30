import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/main.dart';

void main() {
  testWidgets('app shows the onboarding screen', (tester) async {
    await tester.pumpWidget(const StudioApp());
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Amkyaw AI Studio'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });
}
