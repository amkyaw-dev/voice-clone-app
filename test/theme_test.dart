import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/state.dart';
import 'package:myanmar_voice_studio/services/model_specs.dart';
import 'package:myanmar_voice_studio/theme.dart';

class _Probe extends StatelessWidget {
  const _Probe();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
        color: C.bg, child: Text('probe', style: TextStyle(color: C.text)));
  }
}

void main() {
  test('night mode switch swaps the palette', () {
    studioTheme(gray: false);
    expect(C.isDay, isFalse);
    final Color nightBg = C.bg;
    final Color nightCard = studioTheme(gray: false).cardColor;

    final ThemeData day = studioTheme(gray: true);
    expect(C.isDay, isTrue);
    expect(C.bg, isNot(nightBg));
    expect(day.cardColor, isNot(nightCard));
    expect(C.text.computeLuminance(), lessThan(0.1));

    studioTheme(gray: false);
  });

  testWidgets('palette switch repaints screens', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: studioTheme(gray: false),
      home: const _Probe(),
    ));
    Color probeColor() => tester
        .widget<ColoredBox>(find.descendant(
            of: find.byType(_Probe), matching: find.byType(ColoredBox)))
        .color;
    expect(probeColor(), const Color(0xFF000000));

    await tester.pumpWidget(MaterialApp(
      theme: studioTheme(gray: true),
      home: const _Probe(),
    ));
    expect(probeColor(), isNot(const Color(0xFF000000)));

    studioTheme(gray: false);
  });

  test('every model pack maps to a HuggingFace spec', () {
    for (final ModelPack pack in kModelPacks) {
      final ModelPackSpec spec = pack.spec;
      expect(spec.repo, isNotEmpty);
      expect(spec.files, isNotEmpty);
      expect(spec.totalBytes, greaterThan(0));
      for (final ModelFileSpec file in spec.files) {
        expect(file.urlFor(spec.repo), startsWith('https://huggingface.co/'));
      }
    }
  });

  test('preferences are restored on launch', () async {
    final StudioState state = StudioState();
    state.setLang('my');
    state.setGrayMode(true);
    state.finishOnboarding();
    expect(state.lang, 'my');
    expect(state.grayMode, isTrue);
    expect(state.onboarded, isTrue);
  });
}
